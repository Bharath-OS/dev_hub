from __future__ import annotations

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


def test_task_completed_copy_is_encouraging():
    title, body = task_completed_copy(actor="Ada", title="Fix login")
    assert title == "Nice finish 🎉"
    assert "Ada just wrapped up “Fix login”" in body
    assert "completed:" not in body
    assert "🎉" in title


def test_milestone_completed_copy_is_humane():
    title, body = milestone_completed_copy(actor="Ada", title="Launch week")
    assert title == "Milestone reached 🏆"
    assert "Ada closed “Launch week”" in body
    assert "is completed" not in body.lower()
    assert "🏆" in title


def test_assignment_and_reopen_copy_sound_human():
    assigned_title, assigned_body = task_assigned_copy(
        actor="Ada", title="Fix login"
    )
    assert assigned_title == "A task for you"
    assert "asked you to take on" in assigned_body
    assert "assigned you:" not in assigned_body

    reopen_title, reopen_body = task_reopened_copy(actor="Ada", title="Fix login")
    assert reopen_title == "Back on the board"
    assert "Ada reopened" in reopen_body
    assert "was reopened" not in reopen_body


def test_invite_and_announcement_copy_sound_human():
    invite_title, invite_body = workspace_invitation_copy(
        invited_by="Ada",
        workspace_name="Acme",
        role="developer",
    )
    assert invite_title == "You're invited 👋"
    assert "would love you to join Acme as developer" in invite_body

    team_title, team_body = team_added_copy(invited_by="Ada", team_name="Platform")
    assert team_title == "Welcome to the team"
    assert "Jump in whenever you're ready" in team_body

    note_title, note_body = announcement_copy(
        author="Ada", title="Ship day is Friday"
    )
    assert note_title == "A note from Ada"
    assert note_body == "Ship day is Friday"


def test_chat_and_call_copy_sound_human():
    chat_title, chat_body = chat_notification_copy(
        sender_name="Ada",
        team_name="Platform",
        message={"type": "text", "text": "Hello team"},
    )
    assert chat_title == "Ada in Platform"
    assert chat_body == "Hello team"

    pr_title, pr_body = chat_notification_copy(
        sender_name="GitHub",
        team_name="Platform",
        message={
            "type": "pullRequest",
            "prEvent": "prMerged",
            "prTitle": "Fix login",
            "prActorLogin": "ada",
        },
    )
    assert pr_title == "Pull request · Platform"
    assert "ada merged" in pr_body

    call_title, call_body = incoming_call_copy(
        caller_name="Ada",
        team_name="Platform",
        media="video",
    )
    assert call_title == "Ada is calling"
    assert "video call in Platform" in call_body
