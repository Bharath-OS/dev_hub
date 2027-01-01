"""Pure GitHub issue → Firestore task patch rules."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any


def build_issue_task_patch(
    *,
    action: str,
    issue: dict[str, Any],
) -> tuple[dict[str, Any], dict[str, Any]]:
    actor = (issue.get("user") or {}).get("login") or "github"
    number = issue.get("number")
    patch: dict[str, Any] = {
        "updated_at": datetime.now(timezone.utc).isoformat(),
        "lastActorLogin": actor,
        "lastActorUid": "",
    }
    message = f"GitHub issue #{number} updated"
    new_state: str | None = None

    if action == "closed":
        # Completed (not legacy Closed) so Kanban/filter chips stay aligned.
        new_state = "completed"
        message = f"closed issue #{number} on GitHub"
    elif action == "reopened":
        new_state = "open"
        message = f"reopened issue #{number} on GitHub"
        patch["closedViaPullRequest"] = False
    elif action == "opened":
        new_state = "open"
        message = f"opened issue #{number} on GitHub"
        patch["closedViaPullRequest"] = False

    if new_state is not None:
        patch["state"] = new_state

    activity = {
        "type": "statusChanged",
        "message": message,
        "actorLogin": actor,
        "actorUid": None,
        "metadata": {
            "issueNumber": number,
            "issueUrl": issue.get("html_url"),
            "action": action,
            "source": "github_issue",
        },
        "createdAt": datetime.now(timezone.utc).isoformat(),
    }
    return patch, activity


def issue_number_from_payload(issue: dict[str, Any]) -> int | None:
    raw = issue.get("number")
    if raw is None:
        return None
    try:
        return int(raw)
    except (TypeError, ValueError):
        return None