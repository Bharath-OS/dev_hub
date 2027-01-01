"""Persist GitHub App installation metadata on workspaces and team connection status."""

from __future__ import annotations

from typing import Any

from firebase_admin import firestore


INSTALLATION_FIELD = "githubAppInstallation"

STATUS_ACTIVE = "active"
STATUS_PENDING_APPROVAL = "pending_approval"
STATUS_SUSPENDED = "suspended"
STATUS_DISCONNECTED = "disconnected"

REPO_STATUS_CONNECTED = "connected"
REPO_STATUS_DISCONNECTED = "disconnected"
REPO_STATUS_NO_ACCESS = "no_access"


def _now_iso():
    return firestore.SERVER_TIMESTAMP


def installation_from_github(
    installation: dict[str, Any],
    *,
    accessible_repos: list[dict[str, Any]] | None = None,
    status: str | None = None,
    setup_action: str | None = None,
    pending_new_permissions: bool = False,
) -> dict[str, Any]:
    account = installation.get("account") or {}
    repo_sel = installation.get("repository_selection") or "selected"
    normalized_repos: list[dict[str, Any]] = []
    for repo in accessible_repos or []:
        normalized_repos.append(
            {
                "id": int(repo.get("id")),
                "fullName": repo.get("full_name") or "",
                "name": repo.get("name") or "",
            }
        )
    resolved_status = status
    if resolved_status is None:
        if installation.get("suspended_at"):
            resolved_status = STATUS_SUSPENDED
        elif installation.get("suspended_by"):
            resolved_status = STATUS_SUSPENDED
        else:
            resolved_status = STATUS_ACTIVE
    return {
        "installationId": int(installation.get("id")),
        "accountLogin": account.get("login") or "",
        "accountType": account.get("type") or "",
        "status": resolved_status,
        "repositorySelection": repo_sel,
        "accessibleRepositories": normalized_repos,
        "pendingNewPermissions": bool(pending_new_permissions),
        "setupAction": setup_action,
        "updatedAt": _now_iso(),
    }


def write_workspace_installation(
    db: Any,
    workspace_id: str,
    installation_doc: dict[str, Any],
) -> None:
    db.collection("Workspaces").document(workspace_id).set(
        {INSTALLATION_FIELD: installation_doc, "Updated At": _now_iso()},
        merge=True,
    )


def record_removed_github_app_installation(db: Any, workspace_id: str) -> None:
    """Mark the workspace and its teams disconnected after a confirmed uninstall."""
    mark_workspace_disconnected(db, workspace_id)
    disconnect_all_teams_in_workspace(db, workspace_id)


def mark_workspace_disconnected(db: Any, workspace_id: str) -> None:
    db.collection("Workspaces").document(workspace_id).set(
        {
            INSTALLATION_FIELD: {
                "status": STATUS_DISCONNECTED,
                "updatedAt": _now_iso(),
            },
            "Updated At": _now_iso(),
        },
        merge=True,
    )


def find_workspace_by_installation_id(db: Any, installation_id: int) -> str | None:
    snaps = (
        db.collection("Workspaces")
        .where(f"{INSTALLATION_FIELD}.installationId", "==", installation_id)
        .limit(5)
        .stream()
    )
    for snap in snaps:
        return snap.id
    return None


def _team_repo_full_name(data: dict[str, Any]) -> str:
    return str(data.get("linked repo full name") or "").strip()


def _team_repo_id(data: dict[str, Any]) -> int | None:
    raw = data.get("linked repo id")
    if raw is None:
        return None
    try:
        return int(raw)
    except (TypeError, ValueError):
        return None


def update_team_connection_for_repo(
    db: Any,
    *,
    repo_full_name: str,
    repo_id: int | None,
    connection_status: str,
    accessible: bool,
) -> int:
    """Update teams linked to a repo when installation/repos change."""
    updated = 0
    seen: set[tuple[str, str]] = set()

    def _patch_team(ws_id: str, team_id: str, data: dict[str, Any]) -> None:
        key = (ws_id, team_id)
        if key in seen:
            return
        seen.add(key)
        nonlocal updated
        patch: dict[str, Any] = {
            "github repo connection status": connection_status,
            "updated at": _now_iso(),
        }
        if not accessible:
            patch["github repo connection status"] = (
                REPO_STATUS_NO_ACCESS
                if connection_status == REPO_STATUS_DISCONNECTED
                else connection_status
            )
        db.collection("Workspaces").document(ws_id).collection("Teams").document(
            team_id
        ).set(patch, merge=True)
        updated += 1

    full_name = (repo_full_name or "").strip()
    if full_name:
        try:
            snaps = (
                db.collection_group("Teams")
                .where("linked repo full name", "==", full_name)
                .stream()
            )
            for doc in snaps:
                parent = doc.reference.parent.parent
                if parent is None:
                    continue
                _patch_team(parent.id, doc.id, doc.to_dict() or {})
        except Exception:
            pass

    if repo_id is not None:
        try:
            snaps = (
                db.collection_group("Teams")
                .where("linked repo id", "==", repo_id)
                .stream()
            )
            for doc in snaps:
                parent = doc.reference.parent.parent
                if parent is None:
                    continue
                _patch_team(parent.id, doc.id, doc.to_dict() or {})
        except Exception:
            pass

    if not seen:
        for ws in db.collection("Workspaces").stream():
            for team in ws.reference.collection("Teams").stream():
                data = team.to_dict() or {}
                match_name = full_name and _team_repo_full_name(data) == full_name
                match_id = repo_id is not None and _team_repo_id(data) == repo_id
                if match_name or match_id:
                    _patch_team(ws.id, team.id, data)
    return updated


def disconnect_all_teams_in_workspace(db: Any, workspace_id: str) -> int:
    updated = 0
    teams = (
        db.collection("Workspaces")
        .document(workspace_id)
        .collection("Teams")
        .stream()
    )
    for team in teams:
        team.reference.set(
            {
                "github repo connection status": REPO_STATUS_DISCONNECTED,
                "updated at": _now_iso(),
            },
            merge=True,
        )
        updated += 1
    return updated


def repo_is_accessible(
    installation_doc: dict[str, Any],
    *,
    repo_full_name: str,
    repo_id: int | None,
) -> bool:
    status = str(installation_doc.get("status") or "")
    if status not in (STATUS_ACTIVE,):
        return False
    selection = installation_doc.get("repositorySelection") or "selected"
    if selection == "all":
        return True
    repos = installation_doc.get("accessibleRepositories") or []
    full = (repo_full_name or "").strip().lower()
    for entry in repos:
        if repo_id is not None and int(entry.get("id") or 0) == repo_id:
            return True
        if full and str(entry.get("fullName") or "").lower() == full:
            return True
    return False