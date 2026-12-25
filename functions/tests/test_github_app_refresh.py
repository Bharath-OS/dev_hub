from __future__ import annotations

import pytest

from github_app.refresh_installation import resolve_installation_lookup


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
