from __future__ import annotations

from github_app.repo_collaborator import grant_repo_collaborator


class _Response:
    def __init__(self, status_code: int, payload: dict | None = None) -> None:
        self.status_code = status_code
        self._payload = payload or {}

    def json(self) -> dict:
        return self._payload


def test_grants_collaborator_with_installation_token():
    calls: list[tuple] = []

    def put(owner, repo, username, permission, token):
        calls.append((owner, repo, username, permission, token))
        return _Response(201, {"id": 1})

    result = grant_repo_collaborator(
        workspace={
            "githubAppInstallation": {"installationId": 55, "status": "active"},
            "Organization Name": "acme",
        },
        owner="acme",
        repo="app",
        username="sam",
        permission="pull",
        get_token=lambda installation_id: "tok",
        put_collaborator=put,
    )
    assert result.ok is True
    assert result.status == "invited"
    assert calls == [("acme", "app", "sam", "pull", "tok")]


def test_existing_collaborator_is_updated():
    result = grant_repo_collaborator(
        workspace={"githubAppInstallation": {"installationId": 55}},
        owner="acme",
        repo="app",
        username="sam",
        permission="maintain",
        get_token=lambda installation_id: "tok",
        put_collaborator=lambda *args: _Response(204),
    )
    assert result.ok is True
    assert result.status == "updated"


def test_missing_installation_returns_plain_error():
    result = grant_repo_collaborator(
        workspace={"Organization Name": "acme"},
        owner="acme",
        repo="app",
        username="sam",
        permission="pull",
        get_token=lambda installation_id: "tok",
        put_collaborator=lambda *args: _Response(201),
    )
    assert result.ok is False
    assert "github app" in result.error.lower()


def test_missing_fields_are_rejected():
    result = grant_repo_collaborator(
        workspace={"githubAppInstallation": {"installationId": 1}},
        owner="",
        repo="app",
        username="sam",
        permission="pull",
        get_token=lambda installation_id: "tok",
        put_collaborator=lambda *args: _Response(201),
    )
    assert result.ok is False


def test_invalid_permission_is_rejected():
    result = grant_repo_collaborator(
        workspace={"githubAppInstallation": {"installationId": 1}},
        owner="acme",
        repo="app",
        username="sam",
        permission="owner",
        get_token=lambda installation_id: "tok",
        put_collaborator=lambda *args: _Response(201),
    )
    assert result.ok is False
    assert "permission" in result.error.lower()


def test_github_forbidden_is_reported():
    result = grant_repo_collaborator(
        workspace={"githubAppInstallation": {"installationId": 1}},
        owner="acme",
        repo="app",
        username="sam",
        permission="pull",
        get_token=lambda installation_id: "tok",
        put_collaborator=lambda *args: _Response(403),
    )
    assert result.ok is False
    assert "permission" in result.error.lower() or "admin" in result.error.lower()


def test_token_failure_is_reported():
    def boom(installation_id):
        raise RuntimeError("expired")

    result = grant_repo_collaborator(
        workspace={"githubAppInstallation": {"installationId": 1}},
        owner="acme",
        repo="app",
        username="sam",
        permission="pull",
        get_token=boom,
        put_collaborator=lambda *args: _Response(201),
    )
    assert result.ok is False
    assert "github" in result.error.lower()
