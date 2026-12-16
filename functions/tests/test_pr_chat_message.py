from __future__ import annotations

from github_webhook.domain.pr_chat_message import build_pull_request_chat_message


def test_build_chat_message_for_pr_opened():
    msg = build_pull_request_chat_message(
        workspace_id="ws1",
        team_id="team1",
        activity_type="prOpened",
        pr={
            "number": 99,
            "title": "feat: login",
            "html_url": "https://github.com/acme/app/pull/99",
        },
        issue_number=42,
        task_title="Build login screen",
    )
    assert msg["type"] == "pullRequest"
    assert msg["prEvent"] == "prOpened"
    assert msg["senderId"] == "github"
    assert msg["taskId"] == "42"
    assert msg["prNumber"] == 99