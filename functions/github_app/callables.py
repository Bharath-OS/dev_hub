"""Callable Cloud Functions for GitHub App install prep, refresh, and sync."""

from __future__ import annotations

import os
from typing import Any

from firebase_admin import firestore
from firebase_functions import https_fn

from github_app import client as gh_client
from github_app.installation_store import (
    INSTALLATION_FIELD,
    installation_from_github,
    write_workspace_installation,
)
from github_app.state_token import sign_setup_state
from github_app.sync_team import sync_team_repository

_APP_SLUG = "dev-hub-github-app"


def _caller_github_id(req: https_fn.CallableRequest) -> str | None:
    if not req.auth or not req.auth.uid:
        return None
    snap = firestore.client().collection("Users").document(req.auth.uid).get()
    if not snap.exists:
        return None
    data = snap.to_dict() or {}
    raw = data.get("githubId")
    if raw is None:
        return None
    return str(raw).strip()


def _is_workspace_admin(db: Any, workspace_id: str, github_id: str) -> bool:
    snap = db.collection("Workspaces").document(workspace_id).get()
    if not snap.exists:
        return False
    data = snap.to_dict() or {}
    if str(data.get("Admin Id") or "").strip() == github_id:
        return True
    admins = data.get("adminUids") or []
    return any(str(x).strip() == github_id for x in admins)


def _is_workspace_member(db: Any, workspace_id: str, github_id: str) -> bool:
    snap = db.collection("Workspaces").document(workspace_id).get()
    if not snap.exists:
        return False
    data = snap.to_dict() or {}
    members = data.get("memberUids") or []
    admins = data.get("adminUids") or []
    if str(data.get("Admin Id") or "").strip() == github_id:
        return True
    return any(str(x).strip() == github_id for x in members + admins)


@https_fn.on_call(secrets=["GITHUB_APP_STATE_SECRET", "GITHUB_WEBHOOK_SECRET"])
def prepare_github_app_install(req: https_fn.CallableRequest) -> dict[str, Any]:
    """Return signed state and install URL for workspace admins."""
    data = req.data if isinstance(req.data, dict) else {}
    workspace_id = str(data.get("workspaceId") or "").strip()
    github_id = _caller_github_id(req)
    if not workspace_id or not github_id:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
            message="workspaceId and authenticated user are required",
        )
    db = firestore.client()
    if not _is_workspace_admin(db, workspace_id, github_id):
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.PERMISSION_DENIED,
            message="Only workspace admins can connect the GitHub App",
        )
    state = sign_setup_state(workspace_id=workspace_id)
    install_url = (
        f"https://github.com/apps/{_APP_SLUG}/installations/new"
        f"?state={state}"
    )
    return {"state": state, "installUrl": install_url}


@https_fn.on_call(
    secrets=[
        "GITHUB_APP_ID",
        "GITHUB_APP_PRIVATE_KEY",
        "GITHUB_WEBHOOK_SECRET",
        "GITHUB_APP_STATE_SECRET",
    ]
)
def refresh_github_app_installation(req: https_fn.CallableRequest) -> dict[str, Any]:
    data = req.data if isinstance(req.data, dict) else {}
    workspace_id = str(data.get("workspaceId") or "").strip()
    github_id = _caller_github_id(req)
    if not workspace_id or not github_id:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
            message="workspaceId is required",
        )
    db = firestore.client()
    if not _is_workspace_member(db, workspace_id, github_id):
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.PERMISSION_DENIED,
            message="Not a workspace member",
        )
    snap = db.collection("Workspaces").document(workspace_id).get()
    installation = (snap.to_dict() or {}).get(INSTALLATION_FIELD) or {}
    installation_id = installation.get("installationId")
    if not installation_id:
        return {"installation": installation, "refreshed": False}

    installation_id = int(installation_id)
    gh_installation = gh_client.get_installation(installation_id)
    repos = gh_client.list_installation_repositories(installation_id)
    doc = installation_from_github(gh_installation, accessible_repos=repos)
    write_workspace_installation(db, workspace_id, doc)
    return {"installation": doc, "refreshed": True}


@https_fn.on_call(
    secrets=[
        "GITHUB_APP_ID",
        "GITHUB_APP_PRIVATE_KEY",
    ]
)
def sync_team_github(req: https_fn.CallableRequest) -> dict[str, Any]:
    data = req.data if isinstance(req.data, dict) else {}
    workspace_id = str(data.get("workspaceId") or "").strip()
    team_id = str(data.get("teamId") or "").strip()
    github_id = _caller_github_id(req)
    if not workspace_id or not team_id or not github_id:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
            message="workspaceId and teamId are required",
        )
    db = firestore.client()
    if not _is_workspace_member(db, workspace_id, github_id):
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.PERMISSION_DENIED,
            message="Not a workspace member",
        )
    try:
        return sync_team_repository(db, workspace_id=workspace_id, team_id=team_id)
    except ValueError as exc:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            message=str(exc),
        ) from exc