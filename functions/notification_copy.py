"""Shared notification copy for push, inbox, and chat."""

from __future__ import annotations

from typing import Any


def _person(name: str) -> str:
    cleaned = (name or "").strip()
    return cleaned or "Someone"


def _label(title: str, fallback: str) -> str:
    cleaned = (title or "").strip()
    return cleaned or fallback


def _clip(text: str, limit: int = 120) -> str:
    cleaned = (text or "").strip()
    if len(cleaned) <= limit:
        return cleaned
    return cleaned[: limit - 1].rstrip() + "…"


def task_completed_copy(*, actor: str, title: str) -> tuple[str, str]:
    """Encouraging task-completion title and body."""
    person = _person(actor)
    task = _label(title, "a task")
    return (
        "Nice finish 🎉",
        f"{person} just wrapped up “{task}”. Great work!",
    )


def milestone_completed_copy(*, actor: str, title: str) -> tuple[str, str]:
    """Humane milestone-completion title and body."""
    person = _person(actor)
    milestone = _label(title, "a milestone")
    return (
        "Milestone reached 🏆",
        f"{person} closed “{milestone}” for the workspace. Time to celebrate that win!",
    )


def workspace_invitation_copy(
    *,
    invited_by: str,
    workspace_name: str,
    role: str = "",
) -> tuple[str, str]:
    person = _person(invited_by)
    workspace = _label(workspace_name, "a workspace")
    role_bit = f" as {role.strip()}" if role.strip() else ""
    return (
        "You're invited 👋",
        f"{person} would love you to join {workspace}{role_bit}.",
    )


def team_added_copy(*, invited_by: str, team_name: str) -> tuple[str, str]:
    person = _person(invited_by)
    team = _label(team_name, "a team")
    return (
        "Welcome to the team",
        f"{person} added you to {team}. Jump in whenever you're ready.",
    )


def task_assigned_copy(*, actor: str, title: str) -> tuple[str, str]:
    person = _person(actor)
    task = _label(title, "a task")
    return (
        "A task for you",
        f"{person} asked you to take on “{task}”.",
    )


def task_reopened_copy(*, actor: str, title: str) -> tuple[str, str]:
    person = _person(actor)
    task = _label(title, "a task")
    if person == "Someone":
        return (
            "Back on the board",
            f"“{task}” is open again and needs another look.",
        )
    return (
        "Back on the board",
        f"{person} reopened “{task}”. It needs another look.",
    )


def announcement_copy(*, author: str, title: str) -> tuple[str, str]:
    person = _person(author)
    headline = _label(title, "a workspace update")
    return (
        f"A note from {person}",
        _clip(headline),
    )


def chat_notification_copy(
    *,
    sender_name: str,
    team_name: str,
    message: dict[str, Any],
) -> tuple[str, str]:
    sender = _person(sender_name)
    team = _label(team_name, "your team")
    msg_type = (message.get("type") or "text").strip()
    if msg_type == "pullRequest":
        return pull_request_chat_copy(team_name=team, message=message)
    text = (message.get("text") or "").strip()
    body = _clip(text) if text else "Sent a note to the team."
    return (f"{sender} in {team}", body)


def pull_request_chat_copy(
    *,
    team_name: str,
    message: dict[str, Any],
) -> tuple[str, str]:
    actor = _person(str(message.get("prActorLogin") or message.get("senderName") or ""))
    if actor == "GitHub":
        actor = "Someone"
    pr_title = _label(str(message.get("prTitle") or ""), "a pull request")
    event = (message.get("prEvent") or "").strip()
    team = _label(team_name, "your team")
    phrases = {
        "prOpened": f"{actor} opened a pull request for the team: “{pr_title}”.",
        "prApproved": f"{actor} approved “{pr_title}”. Nice progress!",
        "prMerged": f"{actor} merged “{pr_title}”. That work is in!",
        "prClosed": f"{actor} closed “{pr_title}” without merging.",
    }
    body = phrases.get(event, f"{actor} updated “{pr_title}”.")
    return (f"Pull request · {team}", _clip(body))


def incoming_call_copy(
    *,
    caller_name: str,
    team_name: str,
    media: str,
) -> tuple[str, str]:
    caller = _person(caller_name)
    team = _label(team_name, "your team")
    kind = "video" if (media or "").strip() == "video" else "voice"
    return (
        f"{caller} is calling",
        f"Join the {kind} call in {team}.",
    )
