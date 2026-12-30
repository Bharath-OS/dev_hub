"""Callable Cloud Function: Agora RTC token minting."""

from __future__ import annotations

import os
import time

from firebase_functions import https_fn

from agora_uid import agora_uid_from_firebase_auth


def _build_rtc_token(
    app_id: str,
    app_certificate: str,
    channel_name: str,
    uid: int,
    expire_seconds: int = 3600,
) -> str:
    try:
        # The package root exports only the builders, not the role constants.
        from agora_token_builder.RtcTokenBuilder import (
            Role_Publisher,
            RtcTokenBuilder,
        )
    except ImportError as exc:
        raise https_fn.HttpsError(
            "failed-precondition",
            "Agora token builder dependency is not installed on the function.",
        ) from exc

    privilege_expire = int(time.time()) + expire_seconds
    return RtcTokenBuilder.buildTokenWithUid(
        app_id,
        app_certificate,
        channel_name,
        uid,
        Role_Publisher,
        privilege_expire,
    )


def issue_agora_rtc_token(req: https_fn.CallableRequest) -> dict:
    """Returns { token, appId, uid } for the requested channel (testable core).

    Agora uid is always derived from the authenticated Firebase Auth uid so the
    client join uid and token uid cannot diverge. Client-supplied ``uid`` is
    ignored (accepted for backward compatibility with older payloads).
    """
    if not req.auth or not getattr(req.auth, "uid", None):
        raise https_fn.HttpsError("unauthenticated", "Sign in required.")

    app_id = (os.environ.get("AGORA_APP_ID") or "").strip()
    app_certificate = (os.environ.get("AGORA_APP_CERTIFICATE") or "").strip()
    if not app_id or not app_certificate:
        raise https_fn.HttpsError(
            "failed-precondition",
            "Agora is not configured. Set AGORA_APP_ID and AGORA_APP_CERTIFICATE.",
        )

    data = req.data or {}
    channel_name = (data.get("channelName") or data.get("channel_name") or "").strip()
    if not channel_name:
        raise https_fn.HttpsError("invalid-argument", "channelName is required.")

    try:
        uid = agora_uid_from_firebase_auth(req.auth.uid)
    except ValueError as exc:
        raise https_fn.HttpsError("invalid-argument", "uid must be an integer") from exc

    token = _build_rtc_token(app_id, app_certificate, channel_name, uid)
    return {"token": token, "appId": app_id, "uid": uid}


@https_fn.on_call(secrets=["AGORA_APP_ID", "AGORA_APP_CERTIFICATE"])
def agora_rtc_token(req: https_fn.CallableRequest) -> dict:
    return issue_agora_rtc_token(req)
