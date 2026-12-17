"""GitHub App installation webhook event handlers."""

from __future__ import annotations

from typing import Any

from github_app import client as gh_client
from github_app.installation_store import (
    STATUS_ACTIVE,
    STATUS_DISCONNECTED,
    STATUS_PENDING_APPROVAL,
    STATUS_SUSPENDED,
    REPO_STATUS_CONNECTED,
    REPO_STATUS_DISCONNECTED,
    REPO_STATUS_NO_ACCESS,
    disconnect_all_teams_in_workspace,
    find_workspace_by_installation_id,
    installation_from_github,
    update_team_connection_for_repo,
    write_workspace_installation,
)


def _installation_id(payload: dict[str, Any]) -> int | None:
    inst = payload.get("installation") or {}
    raw = inst.get("id")
    if raw is None:
        return None
    try:
        return int(raw)
    except (TypeError, ValueError):
        return None


def _resolve_workspace_id(db: Any, payload: dict[str, Any]) -> str | None:
    inst_id = _installation_id(payload)
    if inst_id is None:
        return None
    return find_workspace_by_installation_id(db, inst_id)


def handle_installation_event(
    db: Any,
    *,
    action: str,
    payload: dict[str, Any],
) -> dict[str, Any]:
    inst = payload.get("installation") or {}
    installation_id = _installation_id(payload)
    if installation_id is None:
        return {"updated": 0, "ignored": True}

    workspace_id = _resolve_workspace_id(db, payload)

    if action == "deleted":
        if workspace_id:
            write_workspace_installation(
                db,
                workspace_id,
                {
                    "installationId": installation_id,
                    "status": STATUS_DISCONNECTED,
                    "updatedAt": installation_from_github(inst).get("updatedAt"),
                },
            )
            disconnect_all_teams_in_workspace(db, workspace_id)
        return {"updated": 1 if workspace_id else 0, "action": action}

    if action == "suspend":
        if workspace_id:
            doc = installation_from_github(inst, status=STATUS_SUSPENDED)
            write_workspace_installation(db, workspace_id, doc)
            disconnect_all_teams_in_workspace(db, workspace_id)
        return {"updated": 1 if workspace_id else 0, "action": action}

    if action == "unsuspend":
        if not workspace_id:
            return {"updated": 0, "action": action}
        repos = gh_client.list_installation_repositories(installation_id)
        doc = installation_from_github(
            inst,
            accessible_repos=repos,
            status=STATUS_ACTIVE,
        )
        write_workspace_installation(db, workspace_id, doc)
        for repo in repos:
            update_team_connection_for_repo(
                db,
                repo_full_name=str(repo.get("full_name") or ""),
                repo_id=int(repo.get("id") or 0) or None,
                connection_status=REPO_STATUS_CONNECTED,
                accessible=True,
            )
        return {"updated": 1, "action": action}

    if action == "new_permissions_accepted":
        if not workspace_id:
            return {"updated": 0, "action": action}
        repos = gh_client.list_installation_repositories(installation_id)
        doc = installation_from_github(
            inst,
            accessible_repos=repos,
            status=STATUS_ACTIVE,
            pending_new_permissions=False,
        )
        write_workspace_installation(db, workspace_id, doc)
        return {"updated": 1, "action": action}

    if action == "created":
        if not workspace_id:
            return {"updated": 0, "action": action}
        repos = gh_client.list_installation_repositories(installation_id)
        doc = installation_from_github(
            inst,
            accessible_repos=repos,
            status=STATUS_ACTIVE,
        )
        write_workspace_installation(db, workspace_id, doc)
        return {"updated": 1, "action": action}

    return {"updated": 0, "ignored": True, "action": action}


def handle_installation_repositories_event(
    db: Any,
    *,
    action: str,
    payload: dict[str, Any],
) -> dict[str, Any]:
    workspace_id = _resolve_workspace_id(db, payload)
    installation_id = _installation_id(payload)
    if workspace_id is None or installation_id is None:
        return {"updated": 0, "ignored": True}

    inst = payload.get("installation") or {}
    repos_added = payload.get("repositories_added") or []
    repos_removed = payload.get("repositories_removed") or []

    if action == "added":
        for repo in repos_added:
            update_team_connection_for_repo(
                db,
                repo_full_name=str(repo.get("full_name") or ""),
                repo_id=int(repo.get("id") or 0) or None,
                connection_status=REPO_STATUS_CONNECTED,
                accessible=True,
            )
        try:
            all_repos = gh_client.list_installation_repositories(installation_id)
            doc = installation_from_github(inst, accessible_repos=all_repos)
            write_workspace_installation(db, workspace_id, doc)
        except Exception:
            pass
        return {"updated": len(repos_added), "action": action}

    if action == "removed":
        for repo in repos_removed:
            update_team_connection_for_repo(
                db,
                repo_full_name=str(repo.get("full_name") or ""),
                repo_id=int(repo.get("id") or 0) or None,
                connection_status=REPO_STATUS_DISCONNECTED,
                accessible=False,
            )
            update_team_connection_for_repo(
                db,
                repo_full_name=str(repo.get("full_name") or ""),
                repo_id=int(repo.get("id") or 0) or None,
                connection_status=REPO_STATUS_NO_ACCESS,
                accessible=False,
            )
        try:
            all_repos = gh_client.list_installation_repositories(installation_id)
            doc = installation_from_github(inst, accessible_repos=all_repos)
            write_workspace_installation(db, workspace_id, doc)
        except Exception:
            pass
        return {"updated": len(repos_removed), "action": action}

    return {"updated": 0, "ignored": True, "action": action}