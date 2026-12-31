from __future__ import annotations

from notification_recipients import (
    chat_message_push_tokens,
    should_notify_issue_reopened,
    should_notify_task_completed,
    tokens_for_assignees,
)


def test_pr_opened_notifies_all_team_members():
    team = ["t1", "t2", "t3"]
    assignees = ["a1"]
    tokens = chat_message_push_tokens(
        message={"type": "pullRequest", "prEvent": "prOpened"},
        team_member_tokens=team,
        assignee_tokens=assignees,
    )
    assert tokens == team


def test_pr_closed_notifies_assignees_only():
    team = ["t1", "t2", "t3"]
    assignees = ["a1", "a2"]
    tokens = chat_message_push_tokens(
        message={"type": "pullRequest", "prEvent": "prClosed"},
        team_member_tokens=team,
        assignee_tokens=assignees,
    )
    assert tokens == assignees
    assert "t1" not in tokens


def test_pr_merged_notifies_all_team_members():
    team = ["t1", "t2", "t3"]
    assignees = ["a1"]
    tokens = chat_message_push_tokens(
        message={"type": "pullRequest", "prEvent": "prMerged"},
        team_member_tokens=team,
        assignee_tokens=assignees,
    )
    assert tokens == team


def test_issue_reopened_detection():
    assert should_notify_issue_reopened(
        before_data={"state": "closed"},
        after_data={"state": "open"},
    )
    assert should_notify_issue_reopened(
        before_data={"state": "completed"},
        after_data={"state": "open"},
    )
    assert not should_notify_issue_reopened(
        before_data={"state": "in_progress"},
        after_data={"state": "open"},
    )
    assert not should_notify_issue_reopened(
        before_data={"state": "closed"},
        after_data={"state": "in_progress"},
    )


def test_task_completed_skipped_when_closed_via_pr_merge():
    assert not should_notify_task_completed(
        before_data={"state": "in_review"},
        after_data={"state": "closed", "closedViaPullRequest": True},
    )
    assert should_notify_task_completed(
        before_data={"state": "in_progress", "closedViaPullRequest": True},
        after_data={"state": "completed", "closedViaPullRequest": True},
    )
    assert should_notify_task_completed(
        before_data={"state": "in_progress"},
        after_data={"state": "closed"},
    )
    assert should_notify_task_completed(
        before_data={"state": "in_progress"},
        after_data={"state": "completed"},
    )
    assert not should_notify_task_completed(
        before_data={"state": "completed"},
        after_data={"state": "completed"},
    )


def test_manual_task_status_chat_uses_team_tokens():
    team = ["t1", "t2"]
    tokens = chat_message_push_tokens(
        message={"type": "taskStatusChanged", "text": "Ada started Fix bug"},
        team_member_tokens=team,
        assignee_tokens=["a1"],
    )
    assert tokens == team


def test_tokens_for_assignees_dedupes():
    def resolve(login: str) -> list[str]:
        return ["shared"] if login in ("u1", "u2") else []

    assert tokens_for_assignees(["u1", "u2"], resolve) == ["shared"]