"""Firestore-triggered push notifications for DevHub.

Events:
  - Workspaces/{ws}/Invitations/{id} created  → invitee
  - Workspaces/{ws}/Members/{id} written      → member when a new team_id is added
  - Workspaces/{ws}/Teams/{team}/Tasks/{id} created → assignees
  - Workspaces/{ws}/Teams/{team}/Tasks/{id} updated → creator when state → closed
"""

from __future__ import annotations

from typing import Any

from firebase_admin import firestore, messaging
from firebase_functions import firestore_fn, options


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


def _send_push(
    *,
    tokens: list[str],
    title: str,
    body: str,
    data: dict[str, str] | None = None,
) -> int:
    unique = list(dict.fromkeys(t for t in tokens if t))
    if not unique:
        print(f"No FCM tokens for notification: {title}")
        return 0

    payload_data = {k: str(v) for k, v in (data or {}).items()}
    messages = [
        messaging.Message(
            token=token,
            notification=messaging.Notification(title=title, body=body),
            data=payload_data,
            android=messaging.AndroidConfig(priority="high"),
        )
        for token in unique
    ]
    response = messaging.send_each(messages)
    print(
        f"Sent '{title}' to {len(unique)} token(s): "
        f"success={response.success_count} failure={response.failure_count}"
    )
    return response.success_count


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
    before_state = str(before_data.get("state") or "").lower()
    after_state = str(after_data.get("state") or "").lower()
    if after_state != "closed" or before_state == "closed":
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
