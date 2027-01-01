from __future__ import annotations

import pytest

from typing import Any

from github_app.installation_store import record_removed_github_app_installation
from github_app.refresh_installation import (
    installation_confirmed_missing,
    resolve_installation_lookup,
)


def test_uses_stored_installation_id_without_lookup():
    calls: list[str] = []

    def lookup_org(login: str):
        calls.append(login)
        return {"id": 99}

    result = resolve_installation_lookup(
        {"githubAppInstallation": {"installationId": 12}, "Organization Name": "acme"},
        lookup_org=lookup_org,
        lookup_user=lambda login: None,
    )

    assert result.installation_id == 12
    assert result.error is None
    assert calls == []


def test_discovers_org_installation_when_id_missing():
    result = resolve_installation_lookup(
        {"Organization Name": "acme"},
        lookup_org=lambda login: {"id": 44} if login == "acme" else None,
        lookup_user=lambda login: None,
    )
    assert result.installation_id == 44
    assert result.error is None


def test_falls_back_to_user_installation_for_personal_account():
    result = resolve_installation_lookup(
        {"Organization Name": "solo-dev"},
        lookup_org=lambda login: None,
        lookup_user=lambda login: {"id": 7} if login == "solo-dev" else None,
    )
    assert result.installation_id == 7


def test_missing_org_name_returns_plain_error():
    result = resolve_installation_lookup(
        {},
        lookup_org=lambda login: {"id": 1},
        lookup_user=lambda login: {"id": 1},
    )
    assert result.installation_id is None
    assert "organization" in (result.error or "").lower()


def test_not_installed_returns_plain_error():
    result = resolve_installation_lookup(
        {"Organization Name": "acme"},
        lookup_org=lambda login: None,
        lookup_user=lambda login: None,
    )
    assert result.installation_id is None
    assert "not installed" in (result.error or "").lower()


def test_lookup_failure_is_reported():
    def boom(login: str):
        raise RuntimeError("GitHub unavailable")

    result = resolve_installation_lookup(
        {"Organization Name": "acme"},
        lookup_org=boom,
        lookup_user=lambda login: None,
    )
    assert result.installation_id is None
    assert "GitHub" in (result.error or "")


def test_blank_stored_id_still_looks_up_org():
    result = resolve_installation_lookup(
        {
            "githubAppInstallation": {"installationId": ""},
            "Organization Name": "  acme  ",
        },
        lookup_org=lambda login: {"id": 3} if login == "acme" else None,
        lookup_user=lambda login: None,
    )
    assert result.installation_id == 3


def test_ignore_stored_id_rediscovers_org_install():
    result = resolve_installation_lookup(
        {
            "githubAppInstallation": {"installationId": 12},
            "Organization Name": "acme",
        },
        lookup_org=lambda login: {"id": 90},
        lookup_user=lambda login: None,
        ignore_stored_id=True,
    )
    assert result.installation_id == 90


def test_invalid_stored_id_falls_back_to_lookup():
    result = resolve_installation_lookup(
        {
            "githubAppInstallation": {"installationId": "nope"},
            "Organization Name": "acme",
        },
        lookup_org=lambda login: {"id": 8},
        lookup_user=lambda login: None,
    )
    assert result.installation_id == 8


class _TeamDoc:
    def __init__(self, patches: list[dict[str, Any]], team_id: str) -> None:
        self._patches = patches
        self._team_id = team_id

    def set(self, data: dict[str, Any], merge: bool = False) -> None:
        self._patches.append({"teamId": self._team_id, "data": data, "merge": merge})


class _TeamSnap:
    def __init__(self, patches: list[dict[str, Any]], team_id: str) -> None:
        self.reference = _TeamDoc(patches, team_id)


class _Teams:
    def __init__(self, patches: list[dict[str, Any]]) -> None:
        self._patches = patches

    def stream(self) -> list[_TeamSnap]:
        return [_TeamSnap(self._patches, "7")]


class _WorkspaceDoc:
    def __init__(self, db: "_FakeDb", workspace_id: str) -> None:
        self._db = db
        self._workspace_id = workspace_id

    def set(self, data: dict[str, Any], merge: bool = False) -> None:
        current = self._db.workspaces.setdefault(self._workspace_id, {})
        if merge and "githubAppInstallation" in data:
            inst = current.setdefault("githubAppInstallation", {})
            inst.update(data["githubAppInstallation"])
            current.update({k: v for k, v in data.items() if k != "githubAppInstallation"})
        else:
            current.update(data)

    def collection(self, name: str) -> _Teams:
        assert name == "Teams"
        return _Teams(self._db.team_patches)


class _FakeDb:
    def __init__(self) -> None:
        self.workspaces: dict[str, dict[str, Any]] = {
            "ws1": {
                "githubAppInstallation": {
                    "installationId": 12,
                    "status": "active",
                }
            }
        }
        self.team_patches: list[dict[str, Any]] = []

    def collection(self, name: str) -> "_FakeDb":
        assert name == "Workspaces"
        return self

    def document(self, workspace_id: str) -> _WorkspaceDoc:
        return _WorkspaceDoc(self, workspace_id)


def test_confirmed_missing_install_is_not_a_lookup_failure():
    missing = resolve_installation_lookup(
        {"Organization Name": "acme"},
        lookup_org=lambda login: None,
        lookup_user=lambda login: None,
    )
    assert installation_confirmed_missing(missing)

    def boom(login: str):
        raise RuntimeError("GitHub unavailable")

    unreachable = resolve_installation_lookup(
        {"Organization Name": "acme"},
        lookup_org=boom,
        lookup_user=lambda login: None,
    )
    assert not installation_confirmed_missing(unreachable)


def test_refresh_disconnect_marks_workspace_and_teams():
    db = _FakeDb()
    record_removed_github_app_installation(db, "ws1")

    installation = db.workspaces["ws1"]["githubAppInstallation"]
    assert installation["status"] == "disconnected"
    assert installation["installationId"] == 12
    assert db.team_patches
    assert db.team_patches[0]["data"]["github repo connection status"] == "disconnected"
