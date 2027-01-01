"""Pure helpers for choosing notification recipients (unit-tested)."""

from __future__ import annotations

from typing import Any, Callable

_PR_ASSIGNEE_ONLY_EVENTS = frozenset({"prClosed"})
_PR_TEAM_WIDE_EVENTS = frozenset({"prOpened", "prApproved", "prMerged"})
_CHAT_CARD_TYPES_WITHOUT_PUSH = frozenset(
    {"taskCreated", "taskStatusChanged", "milestoneCompleted"}
)

_TERMINAL_STATES = frozenset({"closed", "completed"})
_REOPEN_STATES = frozenset({"open", "started", "created", "in_progress"})


def chat_message_should_push(message: dict[str, Any]) -> bool:
    """Task cards stay in chat. Dedicated task notifications cover the people who need them."""
    msg_type = (message.get("type") or "text").strip()
    return msg_type not in _CHAT_CARD_TYPES_WITHOUT_PUSH


def team_chat_mute_applies(message: dict[str, Any]) -> bool:
    """Team mute covers human chat only. Pull request notices still arrive."""
    return (message.get("type") or "text").strip() != "pullRequest"


def chat_message_push_tokens(
    *,
    message: dict[str, Any],
    team_member_tokens: list[str],
    assignee_tokens: list[str],
) -> list[str]:
    """Return FCM tokens for a new team chat message push."""
    if not chat_message_should_push(message):
        return []
    msg_type = (message.get("type") or "text").strip()
    if msg_type == "pullRequest":
        pr_event = (message.get("prEvent") or "").strip()
        if pr_event in _PR_ASSIGNEE_ONLY_EVENTS:
            return list(dict.fromkeys(t for t in assignee_tokens if t))
        if pr_event in _PR_TEAM_WIDE_EVENTS:
            return list(dict.fromkeys(t for t in team_member_tokens if t))
    # text, media, and other human messages.
    return list(dict.fromkeys(t for t in team_member_tokens if t))


def should_notify_milestone_completed(
    *,
    before_data: dict[str, Any],
    after_data: dict[str, Any],
) -> bool:
    """Notify when an open milestone is closed."""
    before_state = str(before_data.get("state") or "").lower()
    after_state = str(after_data.get("state") or "").lower()
    return before_state != "closed" and after_state == "closed"


def should_notify_task_completed(
    *,
    before_data: dict[str, Any],
    after_data: dict[str, Any],
) -> bool:
    """Skip the completion push only on the merge write itself.

    The merge already notifies the team. A later manual completion must
    still notify, even if an older merge left closedViaPullRequest set.
    """
    merge_just_closed = (
        after_data.get("closedViaPullRequest") is True
        and before_data.get("closedViaPullRequest") is not True
    )
    if merge_just_closed:
        return False
    before_state = str(before_data.get("state") or "").lower()
    after_state = str(after_data.get("state") or "").lower()
    if after_state not in _TERMINAL_STATES:
        return False
    if before_state in _TERMINAL_STATES:
        return False
    return True


def should_notify_issue_reopened(
    *,
    before_data: dict[str, Any],
    after_data: dict[str, Any],
) -> bool:
    """GitHub issue `reopened` maps a finished task back to `open`."""
    before_state = str(before_data.get("state") or "").lower()
    after_state = str(after_data.get("state") or "").lower()
    return before_state in _TERMINAL_STATES and after_state == "open"


def should_notify_task_reopened(
    *,
    before_data: dict[str, Any],
    after_data: dict[str, Any],
) -> bool:
    """Manual reopen moves a finished task back to an active DevHub state."""
    before_state = str(before_data.get("state") or "").lower()
    after_state = str(after_data.get("state") or "").lower()
    if before_state not in _TERMINAL_STATES:
        return False
    if after_state == "open":
        return False
    return after_state in _REOPEN_STATES


def _as_logins(value: Any) -> list[str]:
    if not isinstance(value, list):
        return []
    return [str(item).strip() for item in value if str(item).strip()]


def newly_added_assignees(
    *,
    before_data: dict[str, Any],
    after_data: dict[str, Any],
) -> list[str]:
    before = {login.lower() for login in _as_logins(before_data.get("assignees"))}
    added: list[str] = []
    seen: set[str] = set()
    for login in _as_logins(after_data.get("assignees")):
        key = login.lower()
        if key in before or key in seen:
            continue
        seen.add(key)
        added.append(login)
    return added


def task_owner_logins(task: dict[str, Any]) -> list[str]:
    """Creator login plus assignee logins, de-duplicated case-insensitively."""
    logins: list[str] = []
    seen: set[str] = set()
    creator = str(
        task.get("createdByLogin") or task.get("created_by_login") or ""
    ).strip()
    for login in [creator, *_as_logins(task.get("assignees"))]:
        if not login:
            continue
        key = login.lower()
        if key in seen:
            continue
        seen.add(key)
        logins.append(login)
    return logins


def actor_matches(
    *,
    actor_uid: str,
    actor_login: str,
    user_uid: str,
    user_login: str,
) -> bool:
    uid = (actor_uid or "").strip()
    login = (actor_login or "").strip().lower()
    if uid and uid == (user_uid or "").strip():
        return True
    if login and login == (user_login or "").strip().lower():
        return True
    return False


def tokens_for_assignees(
    assignees: list[str],
    resolve_github_username: Callable[[str], list[str]],
) -> list[str]:
    tokens: list[str] = []
    for login in assignees:
        tokens.extend(resolve_github_username(login))
    return list(dict.fromkeys(t for t in tokens if t))
