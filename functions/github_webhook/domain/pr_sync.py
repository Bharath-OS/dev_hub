"""Pure PR → Firestore task patch rules."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

from github_webhook.domain.issue_refs import parse_closing_issue_numbers


_FINISHED_TASK_STATES = frozenset({"completed", "closed"})


def task_accepts_pull_request_update(state: str | None) -> bool:
    """Completed tasks keep their status and linked pull request."""
    return (state or "").strip().lower() not in _FINISHED_TASK_STATES


def linked_pr_payload(pr: dict[str, Any]) -> dict[str, Any]:
    user = pr.get("user") or {}
    return {
        "number": pr.get("number"),
        "html_url": pr.get("html_url"),
        "title": pr.get("title") or "",
        "state": pr.get("state") or "open",
        "merged": bool(pr.get("merged")),
        "author_login": user.get("login") or "",
        "updated_at": pr.get("updated_at")
        or datetime.now(timezone.utc).isoformat(),
    }


def build_pr_task_patch(
    *,
    action: str,
    pr: dict[str, Any],
) -> tuple[dict[str, Any], dict[str, Any]]:
    """Return (task_patch, activity_doc) for one linked issue."""
    linked = linked_pr_payload(pr)
    merged = bool(pr.get("merged"))
    actor = (pr.get("user") or {}).get("login") or "github"
    pr_number = linked["number"]

    patch: dict[str, Any] = {
        "linked_pr": linked,
        "updated_at": datetime.now(timezone.utc).isoformat(),
    }
    activity_type = "updated"
    message = f"updated pull request #{pr_number}"
    new_state: str | None = None

    if action in ("opened", "reopened"):
        new_state = "in_progress"
        activity_type = "prOpened"
        message = f"opened pull request #{pr_number}"
        patch["closedViaPullRequest"] = False
    elif action == "closed" and merged:
        new_state = "completed"
        activity_type = "prMerged"
        message = f"merged pull request #{pr_number}"
        patch["closedViaPullRequest"] = True
    elif action == "closed" and not merged:
        new_state = "in_progress"
        activity_type = "prClosed"
        message = f"closed pull request #{pr_number} without merge"
        patch["closedViaPullRequest"] = False
    else:
        activity_type = "updated"
        message = f"updated pull request #{pr_number}"

    if new_state is not None:
        patch["state"] = new_state

    activity = {
        "type": activity_type,
        "message": message,
        "actorLogin": actor,
        "actorUid": None,
        "metadata": {
            "prNumber": pr_number,
            "prUrl": linked.get("html_url"),
            "action": action,
            "merged": merged,
        },
        "createdAt": datetime.now(timezone.utc).isoformat(),
    }
    return patch, activity


def issue_numbers_for_pr(pr: dict[str, Any]) -> list[int]:
    return parse_closing_issue_numbers(pr.get("title") or "", pr.get("body") or "")