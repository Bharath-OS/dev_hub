"""Grant repository collaborator access with a GitHub App installation token."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Callable

_ALLOWED = {"pull", "triage", "push", "maintain", "admin"}

_MISSING_APP = (
    "Connect the Dev Hub GitHub App for this workspace before granting "
    "repository access."
)
_GITHUB_FAILED = (
    "Could not grant GitHub repository access. Check the GitHub App "
    "installation and try again."
)
_FORBIDDEN = (
    "The GitHub App could not grant repository access. A repository admin "
    "must allow the app to manage collaborators."
)


@dataclass(frozen=True)
class CollaboratorGrant:
    ok: bool
    status: str
    error: str | None


def _installation_id(workspace: dict[str, Any]) -> int | None:
    installation = workspace.get("githubAppInstallation") or {}
    if not isinstance(installation, dict):
        return None
    raw = installation.get("installationId")
    try:
        value = int(raw)
    except (TypeError, ValueError):
        return None
    return value if value > 0 else None


def grant_repo_collaborator(
    *,
    workspace: dict[str, Any],
    owner: str,
    repo: str,
    username: str,
    permission: str,
    get_token: Callable[[int], str],
    put_collaborator: Callable[..., Any],
) -> CollaboratorGrant:
    owner = (owner or "").strip()
    repo = (repo or "").strip().split("/")[-1]
    username = (username or "").strip()
    permission = (permission or "").strip().lower()
    if not owner or not repo or not username:
        return CollaboratorGrant(
            False,
            "",
            "Username, repository owner, and repository name are required.",
        )
    if permission not in _ALLOWED:
        return CollaboratorGrant(
            False,
            "",
            "Choose a valid repository permission.",
        )

    installation_id = _installation_id(workspace)
    if installation_id is None:
        return CollaboratorGrant(False, "", _MISSING_APP)

    try:
        token = get_token(installation_id)
        response = put_collaborator(owner, repo, username, permission, token)
    except Exception:
        return CollaboratorGrant(False, "", _GITHUB_FAILED)

    status_code = int(getattr(response, "status_code", 0) or 0)
    if status_code == 201:
        return CollaboratorGrant(True, "invited", None)
    if status_code in (200, 204):
        return CollaboratorGrant(True, "updated", None)
    if status_code == 403:
        return CollaboratorGrant(False, "", _FORBIDDEN)
    if status_code == 404:
        return CollaboratorGrant(
            False,
            "",
            "GitHub could not find that user or repository.",
        )
    return CollaboratorGrant(False, "", _GITHUB_FAILED)
