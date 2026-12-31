"""Pure helpers for choosing FCM recipients (unit-tested)."""

from __future__ import annotations

from typing import Any, Callable

_PR_ASSIGNEE_ONLY_EVENTS = frozenset({"prClosed"})
_PR_TEAM_WIDE_EVENTS = frozenset({"prOpened", "prApproved", "prMerged"})


def chat_message_push_tokens(
    *,
    message: dict[str, Any],
    team_member_tokens: list[str],
    assignee_tokens: list[str],
) -> list[str]:
    """Return FCM tokens for a new team chat message push."""
    msg_type = (message.get("type") or "text").strip()
    if msg_type == "pullRequest":
        pr_event = (message.get("prEvent") or "").strip()
        if pr_event in _PR_ASSIGNEE_ONLY_EVENTS:
            return list(dict.fromkeys(t for t in assignee_tokens if t))
        if pr_event in _PR_TEAM_WIDE_EVENTS:
            return list(dict.fromkeys(t for t in team_member_tokens if t))
    if msg_type == "taskStatusChanged":
        return list(dict.fromkeys(t for t in team_member_tokens if t))
    # text, taskCreated, media, etc.
    return list(dict.fromkeys(t for t in team_member_tokens if t))


_TERMINAL_STATES = frozenset({"closed", "completed"})


def should_notify_task_completed(
    *,
    before_data: dict[str, Any],
    after_data: dict[str, Any],
) -> bool:
    """Skip the creator push only on the merge write itself.

    The merge already notifies the whole team. A later manual completion must
    still notify the creator, even if an older merge left closedViaPullRequest set.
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
    """GitHub issue `reopened` maps task terminal state → open (not manual workflow)."""
    before_state = str(before_data.get("state") or "").lower()
    after_state = str(after_data.get("state") or "").lower()
    return before_state in _TERMINAL_STATES and after_state == "open"


def tokens_for_assignees(
    assignees: list[str],
    resolve_github_username: Callable[[str], list[str]],
) -> list[str]:
    tokens: list[str] = []
    for login in assignees:
        tokens.extend(resolve_github_username(login))
    return list(dict.fromkeys(t for t in tokens if t))