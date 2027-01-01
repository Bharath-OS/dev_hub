from __future__ import annotations

from notification_recipients import (
    actor_matches,
    chat_message_push_tokens,
    chat_message_should_push,
    should_notify_issue_reopened,
    should_notify_milestone_completed,
    should_notify_task_completed,
    team_chat_mute_applies,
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


def test_task_status_chat_does_not_push():
    tokens = chat_message_push_tokens(
        message={"type": "taskStatusChanged", "text": "Ada completed Fix bug"},
        team_member_tokens=["t1", "t2"],
        assignee_tokens=["a1"],
    )
    assert tokens == []


def test_task_created_chat_does_not_push():
    tokens = chat_message_push_tokens(
        message={"type": "taskCreated", "taskTitle": "Fix bug"},
        team_member_tokens=["t1"],
        assignee_tokens=["a1"],
    )
    assert tokens == []


def test_newly_added_assignees_are_case_insensitive():
    from notification_recipients import newly_added_assignees

    assert newly_added_assignees(
        before_data={"assignees": ["Ada"]},
        after_data={"assignees": ["ada", "Sam"]},
    ) == ["Sam"]


def test_manual_reopen_is_detected_and_github_open_is_not():
    from notification_recipients import should_notify_task_reopened

    assert should_notify_task_reopened(
        before_data={"state": "completed"},
        after_data={"state": "started"},
    )
    assert not should_notify_task_reopened(
        before_data={"state": "completed"},
        after_data={"state": "open"},
    )


def test_task_owner_logins_include_creator_and_assignees():
    from notification_recipients import task_owner_logins

    assert task_owner_logins(
        {"createdByLogin": "Ada", "assignees": ["ada", "Sam"]}
    ) == ["Ada", "Sam"]


def test_actor_is_skipped_by_uid_or_login():
    assert actor_matches(
        actor_uid="u1",
        actor_login="",
        user_uid="u1",
        user_login="ada",
    )
    assert actor_matches(
        actor_uid="",
        actor_login="Ada",
        user_uid="u2",
        user_login="ada",
    )
    assert not actor_matches(
        actor_uid="u1",
        actor_login="ada",
        user_uid="u2",
        user_login="sam",
    )


def test_team_mute_applies_to_human_chat_only():
    assert team_chat_mute_applies({"type": "text"})
    assert not team_chat_mute_applies({"type": "pullRequest", "prEvent": "prOpened"})
    assert not chat_message_should_push({"type": "taskCreated"})
    assert not chat_message_should_push({"type": "milestoneCompleted"})
    assert chat_message_should_push({"type": "pullRequest", "prEvent": "prMerged"})


def test_milestone_completed_only_when_closed():
    assert should_notify_milestone_completed(
        before_data={"state": "open"},
        after_data={"state": "closed"},
    )
    assert not should_notify_milestone_completed(
        before_data={"state": "closed"},
        after_data={"state": "closed"},
    )
    assert not should_notify_milestone_completed(
        before_data={"state": "closed"},
        after_data={"state": "open"},
    )


def test_tokens_for_assignees_dedupes():
    def resolve(login: str) -> list[str]:
        return ["shared"] if login in ("u1", "u2") else []

    assert tokens_for_assignees(["u1", "u2"], resolve) == ["shared"]