"""HMAC-signed state tying GitHub App setup flows to a workspace."""

from __future__ import annotations

import base64
import hashlib
import hmac
import json
import os
import time
from typing import Any


def _secret() -> bytes:
    raw = (
        os.environ.get("GITHUB_APP_STATE_SECRET")
        or os.environ.get("GITHUB_WEBHOOK_SECRET")
        or ""
    ).strip()
    if not raw:
        raise ValueError("Missing GITHUB_APP_STATE_SECRET or GITHUB_WEBHOOK_SECRET")
    return raw.encode("utf-8")


def sign_setup_state(*, workspace_id: str, ttl_seconds: int = 3600) -> str:
    """Return an opaque state string for GitHub App installation URLs."""
    payload: dict[str, Any] = {
        "workspaceId": workspace_id.strip(),
        "exp": int(time.time()) + ttl_seconds,
    }
    body = base64.urlsafe_b64encode(
        json.dumps(payload, separators=(",", ":")).encode()
    ).decode().rstrip("=")
    sig = hmac.new(_secret(), body.encode(), hashlib.sha256).hexdigest()
    return f"{body}.{sig}"


def verify_setup_state(state: str) -> str | None:
    """Verify state and return workspace id, or None if invalid/expired."""
    if not state or "." not in state:
        return None
    body, sig = state.rsplit(".", 1)
    expected = hmac.new(_secret(), body.encode(), hashlib.sha256).hexdigest()
    if not hmac.compare_digest(expected, sig):
        return None
    padded = body + "=" * (-len(body) % 4)
    try:
        payload = json.loads(base64.urlsafe_b64decode(padded.encode()))
    except (json.JSONDecodeError, ValueError):
        return None
    workspace_id = str(payload.get("workspaceId") or "").strip()
    exp = payload.get("exp")
    if not workspace_id or exp is None:
        return None
    try:
        if int(exp) < int(time.time()):
            return None
    except (TypeError, ValueError):
        return None
    return workspace_id