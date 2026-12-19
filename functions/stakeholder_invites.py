"""Firestore-triggered stakeholder invite emails (Resend HTTP API)."""

from __future__ import annotations

import os
from typing import Any
from urllib.parse import urlencode

import requests
from firebase_functions import firestore_fn, options

_DEFAULT_PORTAL_BASE = "https://devhub-stakeholders.web.app"
_DEFAULT_FROM_EMAIL = "DevHub Stakeholders <invites@devhub-stakeholders.web.app>"
_RESEND_API_URL = "https://api.resend.com/emails"


def stakeholder_invite_url(
    *,
    workspace_id: str,
    stakeholder_id: str,
    invite_token: str,
    portal_base: str | None = None,
) -> str:
    base = (portal_base or os.environ.get("STAKEHOLDER_PORTAL_BASE_URL") or _DEFAULT_PORTAL_BASE).rstrip(
        "/"
    )
    query = urlencode(
        {
            "workspaceId": workspace_id,
            "inviteId": stakeholder_id,
            "token": invite_token,
        }
    )
    return f"{base}/invite?{query}"


def should_send_stakeholder_invite_email(
    before: dict[str, Any] | None,
    after: dict[str, Any],
) -> bool:
    """Return True when a transactional invite email should be sent."""
    if (after.get("status") or "").strip() != "pending":
        return False

    if before is None:
        return True

    before_status = (before.get("status") or "").strip()
    if before_status == "rejected" and after.get("status") == "pending":
        return True

    before_notified = before.get("lastNotifiedAt")
    after_notified = after.get("lastNotifiedAt")
    return before_notified != after_notified


def build_stakeholder_invite_email(
    *,
    to_email: str,
    workspace_name: str,
    inviter_label: str,
    invite_url: str,
) -> dict[str, str]:
    workspace_label = (workspace_name or "a workspace").strip() or "a workspace"
    inviter = (inviter_label or "Someone").strip() or "Someone"
    subject = f"{inviter} invited you as a stakeholder for {workspace_label}"
    text = (
        f"{inviter} invited you to participate as a stakeholder for {workspace_label} on DevHub.\n\n"
        f"Open the link below to review and respond to the invitation:\n{invite_url}\n"
    )
    html = f"""
<p>{inviter} invited you to participate as a <strong>stakeholder</strong> for
<strong>{workspace_label}</strong> on DevHub.</p>
<p><a href="{invite_url}">Review invitation</a></p>
<p style="color:#666;font-size:12px;">If the button does not work, copy this URL:<br/>
{invite_url}</p>
""".strip()
    return {
        "to": to_email.strip().lower(),
        "subject": subject,
        "text": text,
        "html": html,
    }


def send_stakeholder_invite_via_resend(
    *,
    api_key: str,
    from_email: str,
    to_email: str,
    subject: str,
    html: str,
    text: str,
) -> None:
    key = (api_key or "").strip()
    if not key:
        raise RuntimeError("RESEND_API_KEY is not configured")

    response = requests.post(
        _RESEND_API_URL,
        headers={
            "Authorization": f"Bearer {key}",
            "Content-Type": "application/json",
        },
        json={
            "from": from_email,
            "to": [to_email],
            "subject": subject,
            "html": html,
            "text": text,
        },
        timeout=30,
    )
    if response.status_code >= 400:
        raise RuntimeError(
            f"Resend API error {response.status_code}: {response.text[:500]}"
        )


def _inviter_label(invited_by: Any) -> str:
    if not isinstance(invited_by, dict):
        return "Someone"
    display = (invited_by.get("displayName") or "").strip()
    if display:
        return display
    github = (invited_by.get("githubId") or "").strip()
    if github:
        return github
    return "Someone"


def _deliver_stakeholder_invite_email(
    *,
    workspace_id: str,
    stakeholder_id: str,
    data: dict[str, Any],
) -> None:
    to_email = (data.get("email") or "").strip().lower()
    invite_token = (data.get("inviteToken") or "").strip()
    if not to_email or not invite_token:
        print(
            f"Skip stakeholder invite email ({workspace_id}/{stakeholder_id}): "
            "missing email or inviteToken"
        )
        return

    invite_url = stakeholder_invite_url(
        workspace_id=workspace_id,
        stakeholder_id=stakeholder_id,
        invite_token=invite_token,
    )
    workspace_name = (data.get("workspaceName") or "").strip()
    inviter_label = _inviter_label(data.get("invitedBy"))
    payload = build_stakeholder_invite_email(
        to_email=to_email,
        workspace_name=workspace_name,
        inviter_label=inviter_label,
        invite_url=invite_url,
    )
    from_email = (
        os.environ.get("STAKEHOLDER_INVITE_FROM_EMAIL") or _DEFAULT_FROM_EMAIL
    ).strip()

    send_stakeholder_invite_via_resend(
        api_key=os.environ.get("RESEND_API_KEY", ""),
        from_email=from_email,
        to_email=payload["to"],
        subject=payload["subject"],
        html=payload["html"],
        text=payload["text"],
    )
    print(
        f"Sent stakeholder invite email to {to_email} "
        f"(workspace={workspace_id}, stakeholder={stakeholder_id})"
    )


@firestore_fn.on_document_created(
    document="Workspaces/{workspaceId}/Stakeholders/{stakeholderId}",
    memory=options.MemoryOption.MB_256,
    secrets=["RESEND_API_KEY"],
)
def on_stakeholder_invite_created(
    event: firestore_fn.Event[firestore_fn.DocumentSnapshot | None],
) -> None:
    if event.data is None:
        return
    data = event.data.to_dict() or {}
    if not should_send_stakeholder_invite_email(None, data):
        return
    _deliver_stakeholder_invite_email(
        workspace_id=event.params["workspaceId"],
        stakeholder_id=event.params["stakeholderId"],
        data=data,
    )


@firestore_fn.on_document_updated(
    document="Workspaces/{workspaceId}/Stakeholders/{stakeholderId}",
    memory=options.MemoryOption.MB_256,
    secrets=["RESEND_API_KEY"],
)
def on_stakeholder_invite_updated(
    event: firestore_fn.Event[
        firestore_fn.Change[firestore_fn.DocumentSnapshot | None]
    ],
) -> None:
    after = event.data.after
    if after is None:
        return
    before_data = (
        event.data.before.to_dict() if event.data.before is not None else None
    )
    after_data = after.to_dict() or {}
    if not should_send_stakeholder_invite_email(before_data, after_data):
        return
    _deliver_stakeholder_invite_email(
        workspace_id=event.params["workspaceId"],
        stakeholder_id=event.params["stakeholderId"],
        data=after_data,
    )