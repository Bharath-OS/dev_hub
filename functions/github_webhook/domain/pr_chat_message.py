"""Build Firestore team chat documents for PR lifecycle events."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

_CHAT_ACTIVITY_TYPES = frozenset(
    {"prOpened", "prMerged", "prClosed", "prApproved"}
)


def should_post_pr_chat(activity_type: str) -> bool:
    return activity_type in _CHAT_ACTIVITY_TYPES


def build_pull_request_chat_message(
    *,
    workspace_id: str,
    team_id: str,
    activity_type: str,
    pr: dict[str, Any],
    issue_number: int,
    task_title: str | None,
    actor_login: str | None = None,
    task_state: str | None = None,
) -> dict[str, Any]:
    """Matches Flutter `MessageModel` / `type: pullRequest` fields."""
    pr_number = pr.get("number")
    title = (pr.get("title") or "").strip() or "Pull request"
    url = pr.get("html_url") or ""
    task_label = (task_title or "").strip() or f"Task #{issue_number}"
    headline = {
        "prOpened": "opened a pull request",
        "prMerged": "merged a pull request",
        "prClosed": "closed a pull request",
        "prApproved": "approved a pull request",
    }.get(activity_type, "updated a pull request")

    message = {
        "workspaceId": workspace_id,
        "teamId": team_id,
        "senderId": "github",
        "senderName": "GitHub",
        "senderAvatarUrl": "",
        "type": "pullRequest",
        "text": f"GitHub {headline} for {task_label}",
        "createdAt": datetime.now(timezone.utc),
        "status": "sent",
        "prEvent": activity_type,
        "prNumber": pr_number,
        "prTitle": title,
        "prUrl": url,
        "taskId": str(issue_number),
        "taskTitle": task_label,
    }
    if actor_login:
        message["prActorLogin"] = actor_login
    if task_state:
        message["taskToStatus"] = task_state
    return message
