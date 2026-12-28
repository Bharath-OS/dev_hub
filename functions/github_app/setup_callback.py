"""GitHub App Setup URL HTTP callback."""

from __future__ import annotations

import logging
import os
from typing import Any
from urllib.parse import quote

from firebase_admin import firestore

from github_app import client as gh_client
from github_app.installation_store import (
    STATUS_ACTIVE,
    STATUS_PENDING_APPROVAL,
    installation_from_github,
    write_workspace_installation,
    _now_iso,
)
from github_app.state_token import verify_setup_state

_LOG = logging.getLogger(__name__)

# Short codes for the client `error` query param (never put raw exceptions there).
ERROR_MISSING_INSTALLATION = "missing_installation"
ERROR_SETUP_FAILED = "setup_failed"


def _redirect_base() -> str:
    raw = (os.environ.get("GITHUB_APP_SETUP_REDIRECT_URL") or "").strip()
    return (raw or "devhub://github-app").rstrip("/")


def handle_setup_callback(req: Any) -> Any:
    from firebase_functions import https_fn

    workspace_id = verify_setup_state(req.args.get("state", ""))
    installation_raw = req.args.get("installation_id")
    setup_action = (req.args.get("setup_action") or "").strip().lower()

    if not workspace_id:
        return https_fn.Response("Invalid or expired setup state", status=400)

    ws_ref = firestore.client().collection("Workspaces").document(workspace_id)
    if not ws_ref.get().exists:
        return https_fn.Response("Workspace not found", status=404)

    if setup_action == "request":
        write_workspace_installation(
            firestore.client(),
            workspace_id,
            {
                "status": STATUS_PENDING_APPROVAL,
                "setupAction": setup_action,
                "updatedAt": _now_iso(),
            },
        )
        target = (
            f"{_redirect_base()}/callback"
            f"?workspaceId={quote(workspace_id)}"
            f"&setupAction=request"
        )
        return https_fn.Response("", status=302, headers={"Location": target})

    if not installation_raw:
        target = (
            f"{_redirect_base()}/callback"
            f"?workspaceId={quote(workspace_id)}"
            f"&error={ERROR_MISSING_INSTALLATION}"
        )
        return https_fn.Response("", status=302, headers={"Location": target})

    try:
        installation_id = int(installation_raw)
    except (TypeError, ValueError):
        return https_fn.Response("Invalid installation_id", status=400)

    try:
        installation = gh_client.get_installation(installation_id)
        repos = gh_client.list_installation_repositories(installation_id)
        doc = installation_from_github(
            installation,
            accessible_repos=repos,
            status=STATUS_ACTIVE,
            setup_action=setup_action or "install",
        )
        write_workspace_installation(firestore.client(), workspace_id, doc)
    except Exception as exc:  # noqa: BLE001
        _LOG.exception(
            "GitHub App setup callback failed for workspace %s: %s",
            workspace_id,
            exc,
        )
        target = (
            f"{_redirect_base()}/callback"
            f"?workspaceId={quote(workspace_id)}"
            f"&error={ERROR_SETUP_FAILED}"
        )
        return https_fn.Response("", status=302, headers={"Location": target})

    target = (
        f"{_redirect_base()}/callback"
        f"?workspaceId={quote(workspace_id)}"
        f"&setupAction={quote(setup_action or 'install')}"
        f"&installationId={installation_id}"
    )
    return https_fn.Response("", status=302, headers={"Location": target})