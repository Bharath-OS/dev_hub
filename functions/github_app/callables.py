"""Callable Cloud Functions for GitHub App install prep, refresh, and sync."""

from __future__ import annotations

import os
from typing import Any

from firebase_admin import firestore
from firebase_functions import https_fn

from requests import HTTPError

from github_app import client as gh_client
from github_app.installation_store import (
    installation_from_github,
    write_workspace_installation,
)
from github_app.refresh_installation import resolve_installation_lookup
from github_app.repo_collaborator import grant_repo_collaborator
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
    workspace = snap.to_dict() or {}

    lookup = resolve_installation_lookup(
        workspace,
        lookup_org=gh_client.get_org_installation,
        lookup_user=gh_client.get_user_installation,
    )
    if lookup.error or lookup.installation_id is None:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            message=lookup.error
            or (
                "Dev Hub GitHub App is not installed on this organization yet. "
                "Install it on GitHub, then tap Refresh status."
            ),
        )

    installation_id = lookup.installation_id
    try:
        gh_installation = gh_client.get_installation(installation_id)
    except HTTPError as exc:
        status = getattr(exc.response, "status_code", None)
        if status != 404:
            raise https_fn.HttpsError(
                code=https_fn.FunctionsErrorCode.UNAVAILABLE,
                message="Could not refresh the GitHub App installation. Try again.",
            ) from exc
        rediscovered = resolve_installation_lookup(
            workspace,
            lookup_org=gh_client.get_org_installation,
            lookup_user=gh_client.get_user_installation,
            ignore_stored_id=True,
        )
        if rediscovered.error or rediscovered.installation_id is None:
            raise https_fn.HttpsError(
                code=https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
                message=rediscovered.error
                or (
                    "Dev Hub GitHub App is no longer installed on this "
                    "organization. Install it again, then tap Refresh status."
                ),
            ) from exc
        installation_id = rediscovered.installation_id
        try:
            gh_installation = gh_client.get_installation(installation_id)
        except HTTPError as retry_exc:
            raise https_fn.HttpsError(
                code=https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
                message=(
                    "Dev Hub GitHub App is no longer installed on this "
                    "organization. Install it again, then tap Refresh status."
                ),
            ) from retry_exc

    try:
        repos = gh_client.list_installation_repositories(installation_id)
    except Exception as exc:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.UNAVAILABLE,
            message="Could not read repositories for this GitHub App installation.",
        ) from exc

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


@https_fn.on_call(
    secrets=[
        "GITHUB_APP_ID",
        "GITHUB_APP_PRIVATE_KEY",
    ]
)
def add_repo_collaborator(req: https_fn.CallableRequest) -> dict[str, Any]:
    data = req.data if isinstance(req.data, dict) else {}
    workspace_id = str(data.get("workspaceId") or "").strip()
    owner = str(data.get("owner") or "").strip()
    repo = str(data.get("repo") or "").strip()
    username = str(data.get("username") or "").strip()
    permission = str(data.get("permission") or "").strip()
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
            message="Only workspace admins can grant repository access",
        )
    snap = db.collection("Workspaces").document(workspace_id).get()
    workspace = snap.to_dict() or {}
    if not owner:
        owner = str(workspace.get("Organization Name") or "").strip()
    result = grant_repo_collaborator(
        workspace=workspace,
        owner=owner,
        repo=repo,
        username=username,
        permission=permission,
        get_token=gh_client.get_installation_access_token,
        put_collaborator=gh_client.put_repo_collaborator,
    )
    if not result.ok:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            message=result.error or "Could not grant repository access.",
        )
    return {"status": result.status, "username": username, "permission": permission}