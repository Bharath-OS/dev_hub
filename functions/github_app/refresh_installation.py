"""Resolve a GitHub App installation id for a workspace refresh."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Callable

Lookup = Callable[[str], dict[str, Any] | None]

_MISSING_ORG = (
    "This workspace has no GitHub organization name, so Dev Hub cannot find "
    "the GitHub App installation."
)
_NOT_INSTALLED = (
    "Dev Hub GitHub App is not installed on this organization yet. "
    "Install it on GitHub, then tap Refresh status."
)
_LOOKUP_FAILED = (
    "Could not reach GitHub to check the app installation. Try again."
)

LOOKUP_FAILED = _LOOKUP_FAILED
MISSING_ORG = _MISSING_ORG


def installation_confirmed_missing(lookup: InstallationLookup) -> bool:
    """True when GitHub was reached and no installation exists for the workspace."""
    if lookup.installation_id is not None:
        return False
    if lookup.error in (LOOKUP_FAILED, MISSING_ORG):
        return False
    return True


@dataclass(frozen=True)
class InstallationLookup:
    installation_id: int | None
    error: str | None


def _parse_installation_id(raw: Any) -> int | None:
    if raw is None:
        return None
    if isinstance(raw, bool):
        return None
    if isinstance(raw, int):
        return raw if raw > 0 else None
    text = str(raw).strip()
    if not text:
        return None
    try:
        value = int(text)
    except (TypeError, ValueError):
        return None
    return value if value > 0 else None


def _account_login(workspace: dict[str, Any]) -> str:
    return str(workspace.get("Organization Name") or "").strip()


def _id_from_lookup(payload: dict[str, Any] | None) -> int | None:
    if not isinstance(payload, dict):
        return None
    return _parse_installation_id(payload.get("id"))


def resolve_installation_lookup(
    workspace: dict[str, Any],
    *,
    lookup_org: Lookup,
    lookup_user: Lookup,
    ignore_stored_id: bool = False,
) -> InstallationLookup:
    """Use a stored installation id, or discover a GitHub-side install."""
    installation = workspace.get("githubAppInstallation") or {}
    if not isinstance(installation, dict):
        installation = {}
    if not ignore_stored_id:
        stored = _parse_installation_id(installation.get("installationId"))
        if stored is not None:
            return InstallationLookup(stored, None)

    login = _account_login(workspace)
    if not login:
        return InstallationLookup(None, _MISSING_ORG)

    try:
        org_install = lookup_org(login)
    except Exception:
        return InstallationLookup(None, _LOOKUP_FAILED)

    found = _id_from_lookup(org_install)
    if found is None:
        try:
            user_install = lookup_user(login)
        except Exception:
            return InstallationLookup(None, _LOOKUP_FAILED)
        found = _id_from_lookup(user_install)

    if found is None:
        return InstallationLookup(None, _NOT_INSTALLED)
    return InstallationLookup(found, None)
