"""Firestore-triggered push notifications for DevHub.

Events:
  - Workspaces/{ws}/Invitations/{id} created  → invitee
  - Workspaces/{ws}/Members/{id} written      → member when a new team_id is added
  - Workspaces/{ws}/Teams/{team}/Tasks/{id} created → assignees
  - Workspaces/{ws}/Teams/{team}/Tasks/{id} updated → creator when state → closed
  - Workspaces/{ws}/Teams/{team}/Messages/{id} created → team members (not sender)
  - Workspaces/{ws}/Teams/{team}/Calls/{id} created → callee (incoming call)
"""

from __future__ import annotations

from typing import Any

from firebase_admin import firestore, messaging
from firebase_functions import firestore_fn, options

from notification_recipients import (
    chat_message_push_tokens,
    should_notify_issue_reopened,
    should_notify_task_completed,
    tokens_for_assignees,
)


def _db() -> Any:
    return firestore.client()


def _as_list(value: Any) -> list[str]:
    if not isinstance(value, list):
        return []
    return [str(item).strip() for item in value if str(item).strip()]


def _team_name(db: Any, workspace_id: str, team_id: str) -> str:
    if not workspace_id or not team_id:
        return "a team"
    snap = (
        db.collection("Workspaces")
        .document(workspace_id)
        .collection("Teams")
        .document(team_id)
        .get()
    )
    if not snap.exists:
        return "a team"
    data = snap.to_dict() or {}
    name = (data.get("name") or data.get("team name") or "").strip()
    return name or "a team"


def _tokens_from_user_doc(data: dict[str, Any] | None) -> list[str]:
    if not data:
        return []
    token = (data.get("fcmToken") or data.get("fcm_token") or "").strip()
    return [token] if token else []


def _tokens_for_uid(db: Any, uid: str) -> list[str]:
    uid = (uid or "").strip()
    if not uid:
        return []
    snap = db.collection("Users").document(uid).get()
    if not snap.exists:
        return []
    return _tokens_from_user_doc(snap.to_dict())


def _tokens_for_github_username(db: Any, login: str) -> list[str]:
    login = (login or "").strip()
    if not login:
        return []
    # Case-sensitive match on stored githubUsername (GitHub logins are
    # case-insensitive, but we store the canonical login from OAuth).
    snaps = (
        db.collection("Users")
        .where("githubUsername", "==", login)
        .limit(5)
        .stream()
    )
    tokens: list[str] = []
    for snap in snaps:
        tokens.extend(_tokens_from_user_doc(snap.to_dict()))
    if tokens:
        return list(dict.fromkeys(tokens))

    # Fallback: case-insensitive scan is too expensive; try lowercase if needed.
    lower = login.lower()
    if lower != login:
        snaps = (
            db.collection("Users")
            .where("githubUsername", "==", lower)
            .limit(5)
            .stream()
        )
        for snap in snaps:
            tokens.extend(_tokens_from_user_doc(snap.to_dict()))
    return list(dict.fromkeys(tokens))


def _tokens_for_github_id(db: Any, github_id: Any) -> list[str]:
    if github_id is None or github_id == "":
        return []
    try:
        numeric = int(github_id)
    except (TypeError, ValueError):
        return []
    snaps = (
        db.collection("Users").where("githubId", "==", numeric).limit(5).stream()
    )
    tokens: list[str] = []
    for snap in snaps:
        tokens.extend(_tokens_from_user_doc(snap.to_dict()))
    return list(dict.fromkeys(tokens))


def _resolve_invitee_tokens(db: Any, data: dict[str, Any]) -> list[str]:
    """Resolve FCM tokens for an invitation / member document."""
    tokens: list[str] = []

    # Prefer Firebase Auth uid when present (Users doc id).
    for key in ("firebaseUid", "firebase_uid", "authUid", "auth_uid"):
        tokens.extend(_tokens_for_uid(db, str(data.get(key) or "")))

    login = (
        data.get("login")
        or data.get("githubUsername")
        or data.get("email")
        or ""
    )
    # InvitationModel stores login-like value in `email` or `uid` sometimes.
    if not str(login).strip():
        login = data.get("uid") or ""
    tokens.extend(_tokens_for_github_username(db, str(login)))

    github_id = data.get("id") or data.get("invitee_id") or data.get("inviteeId")
    tokens.extend(_tokens_for_github_id(db, github_id))

    return list(dict.fromkeys(t for t in tokens if t))


def _chat_notification_body(data: dict[str, Any]) -> str:
    msg_type = (data.get("type") or "text").strip()
    text = (data.get("text") or "").strip()
    if msg_type == "pullRequest":
        title = (data.get("prTitle") or "Pull request").strip()
        return title[:120] if title else "New pull request activity"
    if msg_type == "taskStatusChanged":
        text = (data.get("text") or "").strip()
        return text[:120] if text else "Task status updated"
    if msg_type == "taskCreated":
        title = (data.get("taskTitle") or "Task").strip()
        return f"Task created: {title}"[:120]
    if text:
        return text[:120]
    return "New team message"


def _muted_team_chat_keys(data: dict[str, Any] | None) -> set[str]:
    if not data:
        return set()
    raw = data.get("mutedTeamChatKeys") or []
    if not isinstance(raw, list):
        return set()
    return {str(item).strip() for item in raw if str(item).strip()}


def _push_enabled(data: dict[str, Any] | None) -> bool:
    if not data:
        return True
    return data.get("pushNotificationsEnabled", True) is not False


def _github_id_from_member_doc(member_id: str, data: dict[str, Any]) -> Any:
    if (data.get("id") or data.get("uid")):
        return data.get("id") or data.get("uid")
    return member_id


def _task_assignee_logins(db: Any, *, workspace_id: str, team_id: str, task_id: str) -> list[str]:
    if not task_id:
        return []
    snap = (
        db.collection("Workspaces")
        .document(workspace_id)
        .collection("Teams")
        .document(team_id)
        .collection("Tasks")
        .document(task_id)
        .get()
    )
    if not snap.exists:
        return []
    data = snap.to_dict() or {}
    return _as_list(data.get("assignees"))


def _tokens_for_team_chat_recipients(
    db: Any,
    *,
    workspace_id: str,
    team_id: str,
    sender_uid: str,
) -> list[str]:
    """FCM tokens for workspace members on this team, honouring user prefs."""
    members = (
        db.collection("Workspaces")
        .document(workspace_id)
        .collection("Members")
        .where("team_ids", "array_contains", team_id)
        .stream()
    )

    tokens: list[str] = []
    mute_key = f"{workspace_id}|{team_id}"

    for member_snap in members:
        member_data = member_snap.to_dict() or {}
        github_id = _github_id_from_member_doc(member_snap.id, member_data)
        user_snaps = (
            db.collection("Users").where("githubId", "==", int(github_id)).limit(3).stream()
        )
        for user_snap in user_snaps:
            if user_snap.id == sender_uid:
                continue
            user_data = user_snap.to_dict() or {}
            if not _push_enabled(user_data):
                continue
            if mute_key in _muted_team_chat_keys(user_data):
                continue
            tokens.extend(_tokens_from_user_doc(user_data))

    return list(dict.fromkeys(t for t in tokens if t))


def _send_push(
    *,
    tokens: list[str],
    title: str,
    body: str,
    data: dict[str, str] | None = None,
    android_config: messaging.AndroidConfig | None = None,
) -> int:
    unique = list(dict.fromkeys(t for t in tokens if t))
    if not unique:
        print(f"No FCM tokens for notification: {title}")
        return 0

    payload_data = {k: str(v) for k, v in (data or {}).items()}
    android = android_config or messaging.AndroidConfig(priority="high")
    messages = [
        messaging.Message(
            token=token,
            notification=messaging.Notification(title=title, body=body),
            data=payload_data,
            android=android,
        )
        for token in unique
    ]
    response = messaging.send_each(messages)
    print(
        f"Sent '{title}' to {len(unique)} token(s): "
        f"success={response.success_count} failure={response.failure_count}"
    )
    return response.success_count


def _incoming_call_android_config() -> messaging.AndroidConfig:
    """High-priority heads-up delivery for ringing calls."""
    return messaging.AndroidConfig(
        priority="high",
        notification=messaging.AndroidNotification(
            priority="max",
            sound="default",
            default_vibrate_timings=True,
            visibility="public",
        ),
    )


def build_incoming_call_push_data(
    *,
    workspace_id: str,
    team_id: str,
    call_id: str,
) -> dict[str, str]:
    """Pure helper for incoming-call FCM data payloads (unit-tested)."""
    return {
        "type": "incoming_call",
        "workspaceId": workspace_id,
        "teamId": team_id,
        "callId": call_id,
    }


# ---------------------------------------------------------------------------
# Triggers
# ---------------------------------------------------------------------------


@firestore_fn.on_document_created(
    document="Workspaces/{workspaceId}/Invitations/{invitationId}",
    memory=options.MemoryOption.MB_256,
)
def on_workspace_invitation_created(
    event: firestore_fn.Event[firestore_fn.DocumentSnapshot | None],
) -> None:
    """Notify invitee when a workspace invitation document is created."""
    if event.data is None:
        return
    data = event.data.to_dict() or {}
    workspace_id = event.params["workspaceId"]
    org_name = (data.get("org_name") or "").strip() or "a workspace"
    role = (data.get("role") or "").strip()
    invited_by = (data.get("invited_by") or "").strip() or "Someone"

    db = _db()
    tokens = _resolve_invitee_tokens(db, data)
    role_bit = f" as {role}" if role else ""
    _send_push(
        tokens=tokens,
        title="Workspace invitation",
        body=f"{invited_by} invited you to {org_name}{role_bit}.",
        data={
            "type": "workspace_invitation",
            "workspaceId": workspace_id,
            "invitationId": event.params["invitationId"],
        },
    )


@firestore_fn.on_document_written(
    document="Workspaces/{workspaceId}/Members/{memberId}",
    memory=options.MemoryOption.MB_256,
)
def on_member_team_added(
    event: firestore_fn.Event[
        firestore_fn.Change[firestore_fn.DocumentSnapshot | None]
    ],
) -> None:
    """Notify member when one or more new team_ids are added."""
    after = event.data.after
    if after is None:
        return

    after_data = after.to_dict() or {}
    before_data = (
        event.data.before.to_dict() if event.data.before is not None else {}
    ) or {}

    before_teams = set(_as_list(before_data.get("team_ids")))
    after_teams = set(_as_list(after_data.get("team_ids")))
    added = sorted(after_teams - before_teams)
    if not added:
        return

    workspace_id = event.params["workspaceId"]
    db = _db()
    tokens = _resolve_invitee_tokens(db, after_data)
    invited_by = (after_data.get("invited_by") or "").strip() or "Someone"

    for team_id in added:
        team_label = _team_name(db, workspace_id, team_id)
        _send_push(
            tokens=tokens,
            title="Added to a team",
            body=f"{invited_by} added you to {team_label}.",
            data={
                "type": "team_invitation",
                "workspaceId": workspace_id,
                "teamId": team_id,
                "memberId": event.params["memberId"],
            },
        )


@firestore_fn.on_document_created(
    document="Workspaces/{workspaceId}/Teams/{teamId}/Tasks/{taskId}",
    memory=options.MemoryOption.MB_256,
)
def on_task_created(
    event: firestore_fn.Event[firestore_fn.DocumentSnapshot | None],
) -> None:
    """Notify assignees when a task is created with assignees."""
    if event.data is None:
        return
    data = event.data.to_dict() or {}
    assignees = _as_list(data.get("assignees"))
    if not assignees:
        return

    workspace_id = event.params["workspaceId"]
    team_id = event.params["teamId"]
    task_id = event.params["taskId"]
    title = (data.get("title") or "a task").strip() or "a task"
    creator = (
        (data.get("createdByDisplayName") or data.get("createdByLogin") or "")
        .strip()
        or "Someone"
    )
    creator_login = (data.get("createdByLogin") or "").strip().lower()

    db = _db()
    tokens: list[str] = []
    for login in assignees:
        # Skip notifying the creator if they assigned themselves.
        if creator_login and login.lower() == creator_login:
            continue
        tokens.extend(_tokens_for_github_username(db, login))

    _send_push(
        tokens=tokens,
        title="New task assigned",
        body=f"{creator} assigned you: {title}",
        data={
            "type": "task_assigned",
            "workspaceId": workspace_id,
            "teamId": team_id,
            "taskId": task_id,
        },
    )


@firestore_fn.on_document_updated(
    document="Workspaces/{workspaceId}/Teams/{teamId}/Tasks/{taskId}",
    memory=options.MemoryOption.MB_256,
)
def on_task_issue_reopened(
    event: firestore_fn.Event[
        firestore_fn.Change[firestore_fn.DocumentSnapshot | None]
    ],
) -> None:
    """Notify all team members when a GitHub issue reopen moves state closed → open."""
    before = event.data.before
    after = event.data.after
    if before is None or after is None:
        return

    before_data = before.to_dict() or {}
    after_data = after.to_dict() or {}
    if not should_notify_issue_reopened(
        before_data=before_data,
        after_data=after_data,
    ):
        return

    workspace_id = event.params["workspaceId"]
    team_id = event.params["teamId"]
    task_id = event.params["taskId"]
    title = (after_data.get("title") or "a task").strip() or "a task"

    db = _db()
    tokens = _tokens_for_team_chat_recipients(
        db,
        workspace_id=workspace_id,
        team_id=team_id,
        sender_uid="",
    )
    team_label = _team_name(db, workspace_id, team_id)
    _send_push(
        tokens=tokens,
        title=f"Issue reopened · {team_label}",
        body=f'"{title}" was reopened on GitHub',
        data={
            "type": "issue_reopened",
            "workspaceId": workspace_id,
            "teamId": team_id,
            "taskId": task_id,
        },
    )


@firestore_fn.on_document_updated(
    document="Workspaces/{workspaceId}/Teams/{teamId}/Tasks/{taskId}",
    memory=options.MemoryOption.MB_256,
)
def on_task_completed(
    event: firestore_fn.Event[
        firestore_fn.Change[firestore_fn.DocumentSnapshot | None]
    ],
) -> None:
    """Notify the task creator when state moves to closed (completed)."""
    before = event.data.before
    after = event.data.after
    if before is None or after is None:
        return

    before_data = before.to_dict() or {}
    after_data = after.to_dict() or {}
    if not should_notify_task_completed(
        before_data=before_data,
        after_data=after_data,
    ):
        return

    creator_uid = (
        after_data.get("createdByUid") or after_data.get("created_by_uid") or ""
    ).strip()
    creator_login = (
        after_data.get("createdByLogin") or after_data.get("created_by_login") or ""
    ).strip()

    db = _db()
    tokens = _tokens_for_uid(db, creator_uid)
    if not tokens and creator_login:
        tokens = _tokens_for_github_username(db, creator_login)

    title = (after_data.get("title") or "a task").strip() or "a task"
    # Prefer an assignee login if present for the message body.
    assignees = _as_list(after_data.get("assignees"))
    actor = assignees[0] if assignees else "Someone"

    _send_push(
        tokens=tokens,
        title="Task completed",
        body=f"{actor} completed: {title}",
        data={
            "type": "task_completed",
            "workspaceId": event.params["workspaceId"],
            "teamId": event.params["teamId"],
            "taskId": event.params["taskId"],
        },
    )


@firestore_fn.on_document_created(
    document="Workspaces/{workspaceId}/Teams/{teamId}/Messages/{messageId}",
    memory=options.MemoryOption.MB_256,
)
def on_team_chat_message_created(
    event: firestore_fn.Event[firestore_fn.DocumentSnapshot | None],
) -> None:
    """Notify team members when a new chat message is created (skip sender)."""
    if event.data is None:
        return

    data = event.data.to_dict() or {}
    workspace_id = event.params["workspaceId"]
    team_id = event.params["teamId"]
    sender_uid = (data.get("senderId") or "").strip()
    sender_name = (data.get("senderName") or "Someone").strip() or "Someone"
    task_id = (data.get("taskId") or "").strip()

    db = _db()
    team_tokens = _tokens_for_team_chat_recipients(
        db,
        workspace_id=workspace_id,
        team_id=team_id,
        sender_uid=sender_uid,
    )
    assignee_tokens = tokens_for_assignees(
        _task_assignee_logins(
            db,
            workspace_id=workspace_id,
            team_id=team_id,
            task_id=task_id,
        ),
        lambda login: _tokens_for_github_username(db, login),
    )
    tokens = chat_message_push_tokens(
        message=data,
        team_member_tokens=team_tokens,
        assignee_tokens=assignee_tokens,
    )

    team_label = _team_name(db, workspace_id, team_id)
    body = _chat_notification_body(data)

    payload = {
        "type": "chat_message",
        "workspaceId": workspace_id,
        "teamId": team_id,
        "messageId": event.params["messageId"],
    }
    if task_id:
        payload["taskId"] = task_id

    _send_push(
        tokens=tokens,
        title=f"{sender_name} · {team_label}",
        body=body,
        data=payload,
    )


@firestore_fn.on_document_created(
    document="Workspaces/{workspaceId}/Teams/{teamId}/Calls/{callId}",
    memory=options.MemoryOption.MB_256,
)
def on_team_call_ringing(
    event: firestore_fn.Event[firestore_fn.DocumentSnapshot | None],
) -> None:
    """Notify callee of an incoming 1:1 team call."""
    if event.data is None:
        return
    data = event.data.to_dict() or {}
    if (data.get("status") or "").strip() != "ringing":
        return

    workspace_id = event.params["workspaceId"]
    team_id = event.params["teamId"]
    call_id = event.params["callId"]
    caller_uid = (data.get("callerUid") or "").strip()
    callee_uid = (data.get("calleeUid") or "").strip()
    invitee_uids = _as_list(data.get("inviteeUids"))
    if not invitee_uids and callee_uid:
        invitee_uids = [callee_uid]

    caller_name = (data.get("callerName") or "Someone").strip()
    media = (data.get("mediaType") or "voice").strip()

    db = _db()
    team_label = _team_name(db, workspace_id, team_id)
    title = f"Incoming {'video' if media == 'video' else 'voice'} call"

    for uid in invitee_uids:
        uid = str(uid).strip()
        if not uid or uid == caller_uid:
            continue
        tokens = _tokens_for_uid(db, uid)
        if not tokens:
            continue
        body = f"{caller_name} is calling you in {team_label}"
        _send_push(
            tokens=tokens,
            title=title,
            body=body,
            data=build_incoming_call_push_data(
                workspace_id=workspace_id,
                team_id=team_id,
                call_id=call_id,
            ),
            android_config=_incoming_call_android_config(),
        )
