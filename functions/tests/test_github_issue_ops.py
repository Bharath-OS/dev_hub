from __future__ import annotations

from github_app.issue_ops import (
    create_issue,
    list_org_repositories,
    read_pull_request,
    update_issue,
)
from github_app.sync_team import installation_error_message


class _Response:
    def __init__(self, status_code: int, payload=None) -> None:
        self.status_code = status_code
        self._payload = payload if payload is not None else {}

    def json(self):
        return self._payload


def _workspace(installation_id=41):
    installation = {}
    if installation_id is not None:
        installation["installationId"] = installation_id
    return {"githubAppInstallation": installation, "Organization Name": "acme"}


def test_create_issue_uses_workspace_installation_token():
    calls = []

    def post(owner, repo, body, token):
        calls.append((owner, repo, body, token))
        return _Response(201, {"number": 7, "title": body["title"], "html_url": "https://github.com/acme/app/issues/7"})

    result = create_issue(
        workspace=_workspace(41),
        owner="acme",
        repo="app",
        title="Ship login",
        body="Details",
        assignees=["sam"],
        get_token=lambda installation_id: f"tok-{installation_id}",
        post_issue=post,
    )
    assert result.ok is True
    assert result.payload["number"] == 7
    assert calls == [("acme", "app", {"title": "Ship login", "body": "Details", "assignees": ["sam"]}, "tok-41")]


def test_create_issue_rejects_missing_title_and_repo():
    result = create_issue(
        workspace=_workspace(),
        owner="",
        repo="",
        title="  ",
        body="",
        assignees=[],
        get_token=lambda installation_id: "tok",
        post_issue=lambda *args: _Response(201, {}),
    )
    assert result.ok is False
    assert "title" in result.error.lower()


def test_create_issue_missing_installation_is_plain():
    result = create_issue(
        workspace=_workspace(None),
        owner="acme",
        repo="app",
        title="Ship login",
        body="",
        assignees=[],
        get_token=lambda installation_id: "tok",
        post_issue=lambda *args: _Response(201, {}),
    )
    assert result.ok is False
    assert "GitHub App" in result.error
    assert "Connect" in result.error


def test_create_issue_expired_token_is_plain():
    def boom(installation_id):
        raise RuntimeError("401")

    result = create_issue(
        workspace=_workspace(),
        owner="acme",
        repo="app",
        title="Ship login",
        body="",
        assignees=[],
        get_token=boom,
        post_issue=lambda *args: _Response(201, {}),
    )
    assert result.ok is False
    assert "expired" in result.error.lower() or "Refresh" in result.error


def test_create_issue_forbidden_is_plain():
    result = create_issue(
        workspace=_workspace(),
        owner="acme",
        repo="app",
        title="Ship login",
        body="",
        assignees=[],
        get_token=lambda installation_id: "tok",
        post_issue=lambda *args: _Response(403, {"message": "Resource not accessible"}),
    )
    assert result.ok is False
    assert "permission" in result.error.lower() or "GitHub App" in result.error


def test_two_workspaces_use_their_own_installation():
    seen = []

    def post(owner, repo, body, token):
        seen.append(token)
        return _Response(201, {"number": 1, "title": body["title"]})

    create_issue(
        workspace=_workspace(11),
        owner="acme",
        repo="app",
        title="One",
        body="",
        assignees=[],
        get_token=lambda installation_id: f"tok-{installation_id}",
        post_issue=post,
    )
    create_issue(
        workspace=_workspace(22),
        owner="other",
        repo="app",
        title="Two",
        body="",
        assignees=[],
        get_token=lambda installation_id: f"tok-{installation_id}",
        post_issue=post,
    )
    assert seen == ["tok-11", "tok-22"]


def test_close_issue_sends_closed_state():
    calls = []

    def patch(owner, repo, number, body, token):
        calls.append((owner, repo, number, body, token))
        return _Response(200, {"number": number, "state": "closed", "html_url": "https://example.test"})

    result = update_issue(
        workspace=_workspace(),
        owner="acme",
        repo="app",
        issue_number="9",
        title=None,
        body=None,
        assignees=None,
        state="closed",
        state_reason="completed",
        get_token=lambda installation_id: "tok",
        patch_issue=patch,
    )
    assert result.ok is True
    assert calls[0][3]["state"] == "closed"
    assert calls[0][3]["state_reason"] == "completed"


def test_update_issue_rejects_bad_number():
    result = update_issue(
        workspace=_workspace(),
        owner="acme",
        repo="app",
        issue_number="abc",
        title="Nope",
        body=None,
        assignees=None,
        state=None,
        state_reason=None,
        get_token=lambda installation_id: "tok",
        patch_issue=lambda *args: _Response(200, {}),
    )
    assert result.ok is False
    assert "issue" in result.error.lower()


def test_read_pull_request_uses_installation_token():
    calls = []

    def get_pull(owner, repo, number, token):
        calls.append((owner, repo, number, token))
        return _Response(200, {"number": number, "title": "Fix", "merged": False})

    result = read_pull_request(
        workspace=_workspace(41),
        owner="acme",
        repo="app",
        pull_number=3,
        get_token=lambda installation_id: "tok-41",
        get_pull=get_pull,
    )
    assert result.ok is True
    assert result.payload["number"] == 3
    assert calls == [("acme", "app", 3, "tok-41")]


def test_read_pull_missing_installation():
    result = read_pull_request(
        workspace=_workspace(None),
        owner="acme",
        repo="app",
        pull_number=3,
        get_token=lambda installation_id: "tok",
        get_pull=lambda *args: _Response(200, {}),
    )
    assert result.ok is False
    assert "GitHub App" in result.error


def test_read_pull_not_found():
    result = read_pull_request(
        workspace=_workspace(),
        owner="acme",
        repo="app",
        pull_number=99,
        get_token=lambda installation_id: "tok",
        get_pull=lambda *args: _Response(404, {}),
    )
    assert result.ok is False
    assert "pull request" in result.error.lower()


def test_list_org_repositories_requires_installation():
    result = list_org_repositories(
        org="acme",
        lookup_installation=lambda org: None,
        get_token=lambda installation_id: "tok",
        list_repos=lambda token: [],
    )
    assert result.ok is False
    assert "GitHub App" in result.error


def test_list_org_repositories_returns_installation_repos():
    result = list_org_repositories(
        org="acme",
        lookup_installation=lambda org: {"id": 5},
        get_token=lambda installation_id: "tok-5",
        list_repos=lambda token: [{"id": 1, "full_name": "acme/app", "name": "app"}],
    )
    assert result.ok is True
    assert result.payload[0]["full_name"] == "acme/app"


def test_list_org_repositories_rejects_blank_org():
    result = list_org_repositories(
        org=" ",
        lookup_installation=lambda org: {"id": 5},
        get_token=lambda installation_id: "tok",
        list_repos=lambda token: [],
    )
    assert result.ok is False
    assert "organization" in result.error.lower()


def test_sync_missing_installation_message():
    assert "GitHub App" in installation_error_message(None)
    assert "Refresh" in installation_error_message("expired")
