"""Firestore-triggered push notifications and in-app inbox writes for DevHub."""

from __future__ import annotations

from typing import Any

from firebase_admin import firestore, messaging
from firebase_functions import firestore_fn, options

from notification_copy import (
    announcement_copy,
    chat_notification_copy,
    incoming_call_copy,
    milestone_completed_copy,
    task_assigned_copy,
    task_completed_copy,
    task_reopened_copy,
    team_added_copy,
    workspace_invitation_copy,
)
from notification_recipients import (
    actor_matches,
    chat_message_should_push,
    newly_added_assignees,
    team_chat_mute_applies,
    should_notify_issue_reopened,
    should_notify_milestone_completed,
    should_notify_task_completed,
    should_notify_task_reopened,
    task_owner_logins,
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


def _token_from_user_doc(data: dict[str, Any] | None) -> str:
    if not data:
        return ""
    return (data.get("fcmToken") or data.get("fcm_token") or "").strip()


def _push_enabled(data: dict[str, Any] | None) -> bool:
    if not data:
        return True
    return data.get("pushNotificationsEnabled", True) is not False


def _muted_team_chat_keys(data: dict[str, Any] | None) -> set[str]:
    if not data:
        return set()
    raw = data.get("mutedTeamChatKeys") or []
    if not isinstance(raw, list):
        return set()
    return {str(item).strip() for item in raw if str(item).strip()}


def _user_login(data: dict[str, Any] | None) -> str:
    if not data:
        return ""
    return str(data.get("githubUsername") or "").strip()


def _recipient_from_snap(snap: Any) -> dict[str, Any] | None:
    if snap is None or not snap.exists:
        return None
    data = snap.to_dict() or {}
    return {
        "uid": snap.id,
        "token": _token_from_user_doc(data),
        "pushEnabled": _push_enabled(data),
        "mutedKeys": _muted_team_chat_keys(data),
        "login": _user_login(data),
    }


def _recipient_for_uid(db: Any, uid: str) -> dict[str, Any] | None:
    uid = (uid or "").strip()
    if not uid:
        return None
    return _recipient_from_snap(db.collection("Users").document(uid).get())


def _recipients_for_github_username(db: Any, login: str) -> list[dict[str, Any]]:
    login = (login or "").strip()
    if not login:
        return []
    found: list[dict[str, Any]] = []
    snaps = (
        db.collection("Users").where("githubUsername", "==", login).limit(5).stream()
    )
    for snap in snaps:
        recipient = _recipient_from_snap(snap)
        if recipient:
            found.append(recipient)
    if found:
        return found
    lower = login.lower()
    if lower == login:
        return []
    snaps = (
        db.collection("Users").where("githubUsername", "==", lower).limit(5).stream()
    )
    for snap in snaps:
        recipient = _recipient_from_snap(snap)
        if recipient:
            found.append(recipient)
    return found


def _recipients_for_github_id(db: Any, github_id: Any) -> list[dict[str, Any]]:
    if github_id is None or github_id == "":
        return []
    try:
        numeric = int(github_id)
    except (TypeError, ValueError):
        return []
    found: list[dict[str, Any]] = []
    snaps = db.collection("Users").where("githubId", "==", numeric).limit(5).stream()
    for snap in snaps:
        recipient = _recipient_from_snap(snap)
        if recipient:
            found.append(recipient)
    return found


def _dedupe_recipients(recipients: list[dict[str, Any]]) -> list[dict[str, Any]]:
    seen: set[str] = set()
    unique: list[dict[str, Any]] = []
    for recipient in recipients:
        uid = str(recipient.get("uid") or "")
        if not uid or uid in seen:
            continue
        seen.add(uid)
        unique.append(recipient)
    return unique


def _resolve_invitee_recipients(db: Any, data: dict[str, Any]) -> list[dict[str, Any]]:
    recipients: list[dict[str, Any]] = []
    for key in ("firebaseUid", "firebase_uid", "authUid", "auth_uid"):
        recipient = _recipient_for_uid(db, str(data.get(key) or ""))
        if recipient:
            recipients.append(recipient)
    login = data.get("login") or data.get("githubUsername") or data.get("email") or ""
    if not str(login).strip():
        login = data.get("uid") or ""
    recipients.extend(_recipients_for_github_username(db, str(login)))
    github_id = data.get("id") or data.get("invitee_id") or data.get("inviteeId")
    recipients.extend(_recipients_for_github_id(db, github_id))
    return _dedupe_recipients(recipients)


def _github_id_from_member_doc(member_id: str, data: dict[str, Any]) -> Any:
    if data.get("id") or data.get("uid"):
        return data.get("id") or data.get("uid")
    return member_id


def _team_recipients(
    db: Any,
    *,
    workspace_id: str,
    team_id: str,
) -> list[dict[str, Any]]:
    members = (
        db.collection("Workspaces")
        .document(workspace_id)
        .collection("Members")
        .where("team_ids", "array_contains", team_id)
        .stream()
    )
    recipients: list[dict[str, Any]] = []
    for member_snap in members:
        member_data = member_snap.to_dict() or {}
        github_id = _github_id_from_member_doc(member_snap.id, member_data)
        recipients.extend(_recipients_for_github_id(db, github_id))
    return _dedupe_recipients(recipients)


def _workspace_recipients(db: Any, workspace_id: str) -> list[dict[str, Any]]:
    members = (
        db.collection("Workspaces")
        .document(workspace_id)
        .collection("Members")
        .stream()
    )
    recipients: list[dict[str, Any]] = []
    for member_snap in members:
        member_data = member_snap.to_dict() or {}
        github_id = _github_id_from_member_doc(member_snap.id, member_data)
        recipients.extend(_recipients_for_github_id(db, github_id))
        login = str(
            member_data.get("githubUsername")
            or member_data.get("login")
            or member_data.get("memberName")
            or ""
        ).strip()
        if login:
            recipients.extend(_recipients_for_github_username(db, login))
    return _dedupe_recipients(recipients)


def _recipients_for_logins(db: Any, logins: list[str]) -> list[dict[str, Any]]:
    recipients: list[dict[str, Any]] = []
    for login in logins:
        recipients.extend(_recipients_for_github_username(db, login))
    return _dedupe_recipients(recipients)


def _task_actor(data: dict[str, Any]) -> tuple[str, str]:
    uid = str(data.get("lastActorUid") or data.get("last_actor_uid") or "").strip()
    login = str(
        data.get("lastActorLogin") or data.get("last_actor_login") or ""
    ).strip()
    return uid, login


def _task_actor_name(data: dict[str, Any]) -> str:
    _, login = _task_actor(data)
    return (
        str(data.get("lastActorName") or "").strip()
        or login
        or "Someone"
    )


def _chat_notification_body(data: dict[str, Any]) -> str:
    _, body = chat_notification_copy(
        sender_name=str(data.get("senderName") or "Someone"),
        team_name="your team",
        message=data,
    )
    return body


def _write_inbox(
    db: Any,
    *,
    uid: str,
    notification_id: str,
    title: str,
    body: str,
    data: dict[str, str],
) -> None:
    db.collection("Users").document(uid).collection("Notifications").document(
        notification_id
    ).set(
        {
            "type": data.get("type", ""),
            "title": title,
            "body": body,
            "workspaceId": data.get("workspaceId", ""),
            "teamId": data.get("teamId", ""),
            "taskId": data.get("taskId", ""),
            "milestoneId": data.get("milestoneId", ""),
            "callId": data.get("callId", ""),
            "messageId": data.get("messageId", ""),
            "read": False,
            "createdAt": firestore.SERVER_TIMESTAMP,
        }
    )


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


def _deliver(
    db: Any,
    *,
    recipients: list[dict[str, Any]],
    notification_id: str,
    title: str,
    body: str,
    data: dict[str, str],
    skip_uid: str = "",
    skip_login: str = "",
    mute_key: str = "",
    ignore_push_preference: bool = False,
    android_config: messaging.AndroidConfig | None = None,
) -> None:
    tokens: list[str] = []
    for recipient in _dedupe_recipients(recipients):
        uid = str(recipient.get("uid") or "")
        if actor_matches(
            actor_uid=skip_uid,
            actor_login=skip_login,
            user_uid=uid,
            user_login=str(recipient.get("login") or ""),
        ):
            continue
        if mute_key and mute_key in (recipient.get("mutedKeys") or set()):
            continue
        _write_inbox(
            db,
            uid=uid,
            notification_id=notification_id,
            title=title,
            body=body,
            data=data,
        )
        push_allowed = ignore_push_preference or bool(recipient.get("pushEnabled"))
        token = str(recipient.get("token") or "")
        if push_allowed and token:
            tokens.append(token)
    _send_push(
        tokens=tokens,
        title=title,
        body=body,
        data=data,
        android_config=android_config,
    )


def _incoming_call_android_config() -> messaging.AndroidConfig:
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
    return {
        "type": "incoming_call",
        "workspaceId": workspace_id,
        "teamId": team_id,
        "callId": call_id,
    }


def _notify_task_people(
    db: Any,
    *,
    task: dict[str, Any],
    notification_id: str,
    title: str,
    body: str,
    data: dict[str, str],
    extra_uid: str = "",
) -> None:
    recipients = _recipients_for_logins(db, task_owner_logins(task))
    if extra_uid:
        creator = _recipient_for_uid(db, extra_uid)
        if creator:
            recipients.append(creator)
    actor_uid, actor_login = _task_actor(task)
    _deliver(
        db,
        recipients=recipients,
        notification_id=notification_id,
        title=title,
        body=body,
        data=data,
        skip_uid=actor_uid,
        skip_login=actor_login,
    )


@firestore_fn.on_document_created(
    document="Workspaces/{workspaceId}/Invitations/{invitationId}",
    memory=options.MemoryOption.MB_256,
)
def on_workspace_invitation_created(
    event: firestore_fn.Event[firestore_fn.DocumentSnapshot | None],
) -> None:
    if event.data is None:
        return
    data = event.data.to_dict() or {}
    workspace_id = event.params["workspaceId"]
    org_name = (data.get("org_name") or "").strip() or "a workspace"
    role = (data.get("role") or "").strip()
    invited_by = (data.get("invited_by") or "").strip() or "Someone"
    copy_title, copy_body = workspace_invitation_copy(
        invited_by=invited_by,
        workspace_name=org_name,
        role=role,
    )
    db = _db()
    _deliver(
        db,
        recipients=_resolve_invitee_recipients(db, data),
        notification_id=f"workspace_invitation_{event.params['invitationId']}",
        title=copy_title,
        body=copy_body,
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
    after = event.data.after
    if after is None:
        return
    after_data = after.to_dict() or {}
    before_data = (
        event.data.before.to_dict() if event.data.before is not None else {}
    ) or {}
    added = sorted(
        set(_as_list(after_data.get("team_ids")))
        - set(_as_list(before_data.get("team_ids")))
    )
    if not added:
        return
    workspace_id = event.params["workspaceId"]
    db = _db()
    recipients = _resolve_invitee_recipients(db, after_data)
    invited_by = (after_data.get("invited_by") or "").strip() or "Someone"
    for team_id in added:
        team_label = _team_name(db, workspace_id, team_id)
        copy_title, copy_body = team_added_copy(
            invited_by=invited_by,
            team_name=team_label,
        )
        _deliver(
            db,
            recipients=recipients,
            notification_id=f"team_invitation_{event.params['memberId']}_{team_id}",
            title=copy_title,
            body=copy_body,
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
    creator_uid = str(data.get("createdByUid") or "").strip()
    creator_login = str(data.get("createdByLogin") or "").strip()
    copy_title, copy_body = task_assigned_copy(actor=creator, title=title)
    db = _db()
    _deliver(
        db,
        recipients=_recipients_for_logins(db, assignees),
        notification_id=f"task_assigned_{task_id}",
        title=copy_title,
        body=copy_body,
        data={
            "type": "task_assigned",
            "workspaceId": workspace_id,
            "teamId": team_id,
            "taskId": task_id,
        },
        skip_uid=creator_uid,
        skip_login=creator_login,
    )


@firestore_fn.on_document_updated(
    document="Workspaces/{workspaceId}/Teams/{teamId}/Tasks/{taskId}",
    memory=options.MemoryOption.MB_256,
)
def on_task_assignees_changed(
    event: firestore_fn.Event[
        firestore_fn.Change[firestore_fn.DocumentSnapshot | None]
    ],
) -> None:
    before = event.data.before
    after = event.data.after
    if before is None or after is None:
        return
    before_data = before.to_dict() or {}
    after_data = after.to_dict() or {}
    added = newly_added_assignees(before_data=before_data, after_data=after_data)
    if not added:
        return
    title = (after_data.get("title") or "a task").strip() or "a task"
    actor_uid, actor_login = _task_actor(after_data)
    actor_name = _task_actor_name(after_data)
    copy_title, copy_body = task_assigned_copy(actor=actor_name, title=title)
    db = _db()
    _deliver(
        db,
        recipients=_recipients_for_logins(db, added),
        notification_id=f"task_assigned_{event.params['taskId']}_{event.id}",
        title=copy_title,
        body=copy_body,
        data={
            "type": "task_assigned",
            "workspaceId": event.params["workspaceId"],
            "teamId": event.params["teamId"],
            "taskId": event.params["taskId"],
        },
        skip_uid=actor_uid,
        skip_login=actor_login,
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
    before = event.data.before
    after = event.data.after
    if before is None or after is None:
        return
    before_data = before.to_dict() or {}
    after_data = after.to_dict() or {}
    if not should_notify_issue_reopened(before_data=before_data, after_data=after_data):
        return
    title = (after_data.get("title") or "a task").strip() or "a task"
    copy_title, copy_body = task_reopened_copy(
        actor=_task_actor_name(after_data),
        title=title,
    )
    db = _db()
    _notify_task_people(
        db,
        task=after_data,
        extra_uid=str(after_data.get("createdByUid") or "").strip(),
        notification_id=f"issue_reopened_{event.params['taskId']}_{event.id}",
        title=copy_title,
        body=copy_body,
        data={
            "type": "issue_reopened",
            "workspaceId": event.params["workspaceId"],
            "teamId": event.params["teamId"],
            "taskId": event.params["taskId"],
        },
    )


@firestore_fn.on_document_updated(
    document="Workspaces/{workspaceId}/Teams/{teamId}/Tasks/{taskId}",
    memory=options.MemoryOption.MB_256,
)
def on_task_reopened(
    event: firestore_fn.Event[
        firestore_fn.Change[firestore_fn.DocumentSnapshot | None]
    ],
) -> None:
    before = event.data.before
    after = event.data.after
    if before is None or after is None:
        return
    before_data = before.to_dict() or {}
    after_data = after.to_dict() or {}
    if not should_notify_task_reopened(before_data=before_data, after_data=after_data):
        return
    title = (after_data.get("title") or "a task").strip() or "a task"
    copy_title, copy_body = task_reopened_copy(
        actor=_task_actor_name(after_data),
        title=title,
    )
    db = _db()
    _notify_task_people(
        db,
        task=after_data,
        extra_uid=str(after_data.get("createdByUid") or "").strip(),
        notification_id=f"task_reopened_{event.params['taskId']}_{event.id}",
        title=copy_title,
        body=copy_body,
        data={
            "type": "task_reopened",
            "workspaceId": event.params["workspaceId"],
            "teamId": event.params["teamId"],
            "taskId": event.params["taskId"],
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
    before = event.data.before
    after = event.data.after
    if before is None or after is None:
        return
    before_data = before.to_dict() or {}
    after_data = after.to_dict() or {}
    if not should_notify_task_completed(before_data=before_data, after_data=after_data):
        return
    title = (after_data.get("title") or "a task").strip() or "a task"
    _, actor_login = _task_actor(after_data)
    actor = (
        str(after_data.get("lastActorName") or "").strip()
        or actor_login
        or "Someone"
    )
    copy_title, copy_body = task_completed_copy(actor=actor, title=title)
    db = _db()
    _notify_task_people(
        db,
        task=after_data,
        extra_uid=str(
            after_data.get("createdByUid") or after_data.get("created_by_uid") or ""
        ).strip(),
        notification_id=f"task_completed_{event.params['taskId']}_{event.id}",
        title=copy_title,
        body=copy_body,
        data={
            "type": "task_completed",
            "workspaceId": event.params["workspaceId"],
            "teamId": event.params["teamId"],
            "taskId": event.params["taskId"],
        },
    )


def _milestone_actor(data: dict[str, Any]) -> tuple[str, str, str]:
    uid = str(data.get("lastActorUid") or "").strip()
    login = str(data.get("lastActorLogin") or "").strip()
    name = str(data.get("lastActorName") or login or "").strip()
    return uid, login, name


def _post_milestone_completed_chat(
    db: Any,
    *,
    workspace_id: str,
    milestone_id: str,
    event_id: str,
    actor_uid: str,
    actor_name: str,
    milestone_title: str,
    headline: str,
    body: str,
) -> None:
    teams = (
        db.collection("Workspaces")
        .document(workspace_id)
        .collection("Teams")
        .stream()
    )
    sender_id = actor_uid or "system"
    sender_name = actor_name or "Someone"
    for team_snap in teams:
        team_id = team_snap.id
        message_id = f"milestoneCompleted_{milestone_id}_{event_id}"
        (
            db.collection("Workspaces")
            .document(workspace_id)
            .collection("Teams")
            .document(team_id)
            .collection("Messages")
            .document(message_id)
            .set(
                {
                    "id": message_id,
                    "workspaceId": workspace_id,
                    "teamId": team_id,
                    "senderId": sender_id,
                    "senderName": sender_name,
                    "senderAvatarUrl": "",
                    "type": "milestoneCompleted",
                    "text": body,
                    "milestoneHeadline": headline,
                    "milestoneId": milestone_id,
                    "milestoneTitle": milestone_title,
                    "createdAt": firestore.SERVER_TIMESTAMP,
                    "status": "sent",
                }
            )
        )


@firestore_fn.on_document_updated(
    document="Workspaces/{workspaceId}/Milestones/{milestoneId}",
    memory=options.MemoryOption.MB_256,
)
def on_milestone_completed(
    event: firestore_fn.Event[
        firestore_fn.Change[firestore_fn.DocumentSnapshot | None]
    ],
) -> None:
    before = event.data.before
    after = event.data.after
    if before is None or after is None:
        return
    before_data = before.to_dict() or {}
    after_data = after.to_dict() or {}
    if not should_notify_milestone_completed(
        before_data=before_data, after_data=after_data
    ):
        return
    workspace_id = event.params["workspaceId"]
    milestone_id = event.params["milestoneId"]
    title = (after_data.get("title") or "a milestone").strip() or "a milestone"
    actor_uid, actor_login, actor_name = _milestone_actor(after_data)
    actor = actor_name or actor_login or "Someone"
    copy_title, copy_body = milestone_completed_copy(actor=actor, title=title)
    db = _db()
    try:
        _post_milestone_completed_chat(
            db,
            workspace_id=workspace_id,
            milestone_id=milestone_id,
            event_id=event.id,
            actor_uid=actor_uid,
            actor_name=actor,
            milestone_title=title,
            headline=copy_title,
            body=copy_body,
        )
    except Exception as error:  # noqa: BLE001
        print(f"Milestone chat post failed: {error}")
    _deliver(
        db,
        recipients=_workspace_recipients(db, workspace_id),
        notification_id=f"milestone_completed_{milestone_id}_{event.id}",
        title=copy_title,
        body=copy_body,
        data={
            "type": "milestone_completed",
            "workspaceId": workspace_id,
            "milestoneId": milestone_id,
        },
        skip_uid=actor_uid,
        skip_login=actor_login,
    )


@firestore_fn.on_document_created(
    document="Workspaces/{workspaceId}/Teams/{teamId}/Messages/{messageId}",
    memory=options.MemoryOption.MB_256,
)
def on_team_chat_message_created(
    event: firestore_fn.Event[firestore_fn.DocumentSnapshot | None],
) -> None:
    if event.data is None:
        return
    data = event.data.to_dict() or {}
    if not chat_message_should_push(data):
        return
    workspace_id = event.params["workspaceId"]
    team_id = event.params["teamId"]
    sender_uid = (data.get("senderId") or "").strip()
    sender_name = (data.get("senderName") or "Someone").strip() or "Someone"
    task_id = (data.get("taskId") or "").strip()
    pr_actor = str(data.get("prActorLogin") or "").strip()
    db = _db()
    if (data.get("type") or "") == "pullRequest" and (
        data.get("prEvent") or ""
    ) == "prClosed":
        assignee_logins: list[str] = []
        if task_id:
            task_snap = (
                db.collection("Workspaces")
                .document(workspace_id)
                .collection("Teams")
                .document(team_id)
                .collection("Tasks")
                .document(task_id)
                .get()
            )
            assignee_logins = _as_list((task_snap.to_dict() or {}).get("assignees"))
        recipients = _recipients_for_logins(db, assignee_logins)
    else:
        recipients = [
            recipient
            for recipient in _team_recipients(
                db, workspace_id=workspace_id, team_id=team_id
            )
            if recipient.get("uid") != sender_uid
        ]

    team_label = _team_name(db, workspace_id, team_id)
    copy_title, copy_body = chat_notification_copy(
        sender_name=sender_name,
        team_name=team_label,
        message=data,
    )
    payload = {
        "type": "chat_message",
        "workspaceId": workspace_id,
        "teamId": team_id,
        "messageId": event.params["messageId"],
    }
    if task_id:
        payload["taskId"] = task_id
    _deliver(
        db,
        recipients=recipients,
        notification_id=f"chat_message_{event.params['messageId']}",
        title=copy_title,
        body=copy_body,
        data=payload,
        skip_uid=sender_uid if sender_uid != "github" else "",
        skip_login=pr_actor,
        mute_key=(
            f"{workspace_id}|{team_id}" if team_chat_mute_applies(data) else ""
        ),
    )


@firestore_fn.on_document_created(
    document="Workspaces/{workspaceId}/Announcements/{announcementId}",
    memory=options.MemoryOption.MB_256,
)
def on_announcement_created(
    event: firestore_fn.Event[firestore_fn.DocumentSnapshot | None],
) -> None:
    if event.data is None:
        return
    data = event.data.to_dict() or {}
    workspace_id = event.params["workspaceId"]
    title = (data.get("title") or "Announcement").strip() or "Announcement"
    author_uid = str(data.get("createdByUid") or "").strip()
    author_name = str(data.get("createdByName") or "Someone").strip() or "Someone"
    copy_title, copy_body = announcement_copy(author=author_name, title=title)
    db = _db()
    _deliver(
        db,
        recipients=_workspace_recipients(db, workspace_id),
        notification_id=f"announcement_{event.params['announcementId']}",
        title=copy_title,
        body=copy_body,
        data={
            "type": "announcement",
            "workspaceId": workspace_id,
        },
        skip_uid=author_uid,
    )


def announcement_message_push_data(
    *,
    workspace_id: str,
    message_id: str,
) -> dict[str, str]:
    return {
        "type": "announcement",
        "workspaceId": workspace_id,
        "messageId": message_id,
    }


@firestore_fn.on_document_created(
    document="Workspaces/{workspaceId}/AnnouncementMessages/{messageId}",
    memory=options.MemoryOption.MB_256,
)
def on_announcement_message_created(
    event: firestore_fn.Event[firestore_fn.DocumentSnapshot | None],
) -> None:
    if event.data is None:
        return
    data = event.data.to_dict() or {}
    workspace_id = event.params["workspaceId"]
    message_id = event.params["messageId"]
    sender_uid = str(data.get("senderId") or "").strip()
    sender_name = str(data.get("senderName") or "Someone").strip() or "Someone"
    copy_title, copy_body = chat_notification_copy(
        sender_name=sender_name,
        team_name="Announcements",
        message=data,
    )
    db = _db()
    _deliver(
        db,
        recipients=_workspace_recipients(db, workspace_id),
        notification_id=f"announcement_message_{message_id}",
        title=copy_title,
        body=copy_body,
        data=announcement_message_push_data(
            workspace_id=workspace_id,
            message_id=message_id,
        ),
        skip_uid=sender_uid,
    )


@firestore_fn.on_document_created(
    document="Workspaces/{workspaceId}/Teams/{teamId}/Calls/{callId}",
    memory=options.MemoryOption.MB_256,
)
def on_team_call_ringing(
    event: firestore_fn.Event[firestore_fn.DocumentSnapshot | None],
) -> None:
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
    title, call_body = incoming_call_copy(
        caller_name=caller_name,
        team_name=team_label,
        media=media,
    )
    recipients: list[dict[str, Any]] = []
    for uid in invitee_uids:
        uid = str(uid).strip()
        if not uid or uid == caller_uid:
            continue
        recipient = _recipient_for_uid(db, uid)
        if recipient:
            recipients.append(recipient)
    _deliver(
        db,
        recipients=recipients,
        notification_id=f"incoming_call_{call_id}",
        title=title,
        body=call_body,
        data=build_incoming_call_push_data(
            workspace_id=workspace_id,
            team_id=team_id,
            call_id=call_id,
        ),
        skip_uid=caller_uid,
        ignore_push_preference=True,
        android_config=_incoming_call_android_config(),
    )
