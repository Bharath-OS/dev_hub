"""Firestore-triggered stakeholder invite emails (SMTP preferred, Resend fallback)."""

from __future__ import annotations

import os
import smtplib
from datetime import datetime, timezone
from email.message import EmailMessage
from typing import Any, Literal
from urllib.parse import urlencode

import requests
from firebase_admin import firestore
from firebase_functions import firestore_fn, options

# Delivery receipts live OUTSIDE the Stakeholders portal contract:
# Workspaces/{wid}/StakeholderInviteDeliveries/{stakeholderId}
_DELIVERY_COLLECTION = "StakeholderInviteDeliveries"
_DELIVERY_STATUS_SENDING = "sending"
_DELIVERY_STATUS_SENT = "sent"
_DELIVERY_STATUS_FAILED = "failed"

_DEFAULT_PORTAL_BASE = "https://devhub-stakeholders.web.app"
_DEFAULT_RESEND_FROM_EMAIL = (
    "DevHub Stakeholders <invites@devhub-stakeholders.web.app>"
)
_DEFAULT_SMTP_HOST = "smtp.gmail.com"
_DEFAULT_SMTP_PORT = 587
_DEFAULT_FROM_DISPLAY_NAME = "Dev Hub"
_RESEND_API_URL = "https://api.resend.com/emails"

Transport = Literal["smtp", "resend"]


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


def _smtp_credentials() -> tuple[str, str]:
    username = (os.environ.get("SMTP_USERNAME") or "").strip()
    password = (os.environ.get("SMTP_PASSWORD") or "").strip()
    return username, password


def select_stakeholder_invite_transport() -> Transport | None:
    """Prefer SMTP when both credentials are set; otherwise Resend; else None."""
    username, password = _smtp_credentials()
    if username and password:
        return "smtp"
    if (os.environ.get("RESEND_API_KEY") or "").strip():
        return "resend"
    return None


def resolve_stakeholder_invite_from_email(*, smtp_username: str = "") -> str:
    """Resolve From header. Explicit env wins; SMTP defaults to 'Dev Hub <username>'."""
    explicit = (os.environ.get("STAKEHOLDER_INVITE_FROM_EMAIL") or "").strip()
    if explicit:
        return explicit
    user = (smtp_username or "").strip()
    if user:
        return f"{_DEFAULT_FROM_DISPLAY_NAME} <{user}>"
    return _DEFAULT_RESEND_FROM_EMAIL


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


def send_stakeholder_invite_via_smtp(
    *,
    host: str,
    port: int,
    username: str,
    password: str,
    from_email: str,
    to_email: str,
    subject: str,
    html: str,
    text: str,
) -> None:
    user = (username or "").strip()
    pwd = (password or "").strip()
    if not user or not pwd:
        raise RuntimeError("SMTP_USERNAME and SMTP_PASSWORD are required")

    message = EmailMessage()
    message["From"] = from_email
    message["To"] = to_email
    message["Subject"] = subject
    message.set_content(text)
    message.add_alternative(html, subtype="html")

    try:
        with smtplib.SMTP(host, port, timeout=30) as smtp:
            smtp.starttls()
            try:
                smtp.login(user, pwd)
            except smtplib.SMTPAuthenticationError:
                raise RuntimeError("SMTP authentication failed") from None
            except Exception as exc:
                # Never include raw exception text — providers may echo credentials.
                detail = str(exc).lower()
                if "auth" in detail or "password" in detail:
                    raise RuntimeError("SMTP authentication failed") from None
                raise RuntimeError("SMTP send failed") from None
            smtp.send_message(message)
    except RuntimeError:
        raise
    except TimeoutError:
        raise RuntimeError("SMTP connection failed: timed out") from None
    except OSError:
        raise RuntimeError("SMTP connection failed") from None
    except smtplib.SMTPException:
        raise RuntimeError("SMTP send failed") from None


def send_stakeholder_invite_email(
    *,
    to_email: str,
    subject: str,
    html: str,
    text: str,
) -> bool:
    """Send via SMTP when configured, else Resend.

    Returns True when a message was handed to a transport. Logs and returns
    False (no crash) when neither SMTP nor Resend is configured.
    """
    transport = select_stakeholder_invite_transport()
    if transport is None:
        print(
            "Skip stakeholder invite email: no email transport configured "
            "(set SMTP_USERNAME+SMTP_PASSWORD or RESEND_API_KEY)"
        )
        return False

    if transport == "smtp":
        username, password = _smtp_credentials()
        host = (os.environ.get("SMTP_HOST") or _DEFAULT_SMTP_HOST).strip() or _DEFAULT_SMTP_HOST
        port_raw = (os.environ.get("SMTP_PORT") or str(_DEFAULT_SMTP_PORT)).strip()
        try:
            port = int(port_raw)
        except ValueError:
            port = _DEFAULT_SMTP_PORT
        from_email = resolve_stakeholder_invite_from_email(smtp_username=username)
        send_stakeholder_invite_via_smtp(
            host=host,
            port=port,
            username=username,
            password=password,
            from_email=from_email,
            to_email=to_email,
            subject=subject,
            html=html,
            text=text,
        )
        return True

    from_email = resolve_stakeholder_invite_from_email()
    send_stakeholder_invite_via_resend(
        api_key=os.environ.get("RESEND_API_KEY", ""),
        from_email=from_email,
        to_email=to_email,
        subject=subject,
        html=html,
        text=text,
    )
    return True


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


def _delivery_reason_parts(exc: BaseException | str) -> tuple[str, str]:
    """Map exceptions to (reasonCode, friendly reason) — never raw dumps."""
    text = str(exc).strip()
    lower = text.lower()
    if "not configured" in lower or "no email transport" in lower:
        return "not_configured", "Email delivery is not configured"
    if "authentication failed" in lower:
        return "smtp_auth_failed", "Email authentication failed"
    if "timed out" in lower or "timeout" in lower:
        return "timeout", "Email provider timed out"
    if "connection failed" in lower or "connection refused" in lower:
        return "connection_failed", "Could not connect to email provider"
    if "resend api error" in lower or "provider rejected" in lower:
        return "provider_rejected", "Email provider rejected the message"
    if "smtp send failed" in lower or "send failed" in lower:
        return "send_failed", "Email send failed"
    if (
        "missing email" in lower
        or "invitetoken" in lower
        or "missing email or token" in lower
    ):
        return "missing_invite_fields", "Invite is missing email or token"
    # Unknown / secret-looking — keep details in logs only.
    print(f"Unmapped stakeholder invite delivery error: {text[:500]}")
    return "unknown", "Email send failed"


def _short_delivery_reason(exc: BaseException | str) -> str:
    """User/ops-safe reason — never include credentials or long dumps."""
    return _delivery_reason_parts(exc)[1]


def record_stakeholder_invite_delivery(
    *,
    workspace_id: str,
    stakeholder_id: str,
    status: str,
    email: str = "",
    reason: str | None = None,
    db: Any | None = None,
) -> bool:
    """Write send result to StakeholderInviteDeliveries (not Stakeholders).

    Returns True when the write succeeded. Callers must still send email even
    when this returns False (log-only failure).
    """
    client = db if db is not None else firestore.client()
    payload: dict[str, Any] = {
        "status": status,
        "updatedAt": datetime.now(timezone.utc),
    }
    if email:
        payload["email"] = email.strip().lower()
    if reason:
        code, friendly = _delivery_reason_parts(reason)
        payload["reason"] = friendly
        payload["reasonCode"] = code
    elif status == _DELIVERY_STATUS_SENT:
        payload["reason"] = None
        payload["reasonCode"] = None
    try:
        client.collection("Workspaces").document(workspace_id).collection(
            _DELIVERY_COLLECTION
        ).document(stakeholder_id).set(payload, merge=True)
        return True
    except Exception as exc:  # noqa: BLE001 — never block email on receipt write
        print(
            f"Failed to record stakeholder invite delivery "
            f"(workspace={workspace_id}, stakeholder={stakeholder_id}, "
            f"status={status}): {_short_delivery_reason(exc)}"
        )
        return False


def _deliver_stakeholder_invite_email(
    *,
    workspace_id: str,
    stakeholder_id: str,
    data: dict[str, Any],
    db: Any | None = None,
) -> None:
    to_email = (data.get("email") or "").strip().lower()
    invite_token = (data.get("inviteToken") or "").strip()
    if not to_email or not invite_token:
        reason = "Invite is missing email or token"
        print(
            f"Skip stakeholder invite email ({workspace_id}/{stakeholder_id}): "
            f"{reason}"
        )
        record_stakeholder_invite_delivery(
            workspace_id=workspace_id,
            stakeholder_id=stakeholder_id,
            status=_DELIVERY_STATUS_FAILED,
            email=to_email,
            reason=reason,
            db=db,
        )
        return

    # If the initial receipt write fails, still send the email.
    record_stakeholder_invite_delivery(
        workspace_id=workspace_id,
        stakeholder_id=stakeholder_id,
        status=_DELIVERY_STATUS_SENDING,
        email=to_email,
        db=db,
    )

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

    try:
        sent = send_stakeholder_invite_email(
            to_email=payload["to"],
            subject=payload["subject"],
            html=payload["html"],
            text=payload["text"],
        )
    except Exception as exc:
        reason = _short_delivery_reason(exc)
        print(
            f"Stakeholder invite email FAILED "
            f"(workspace={workspace_id}, stakeholder={stakeholder_id}, "
            f"to={to_email}): {reason}"
        )
        record_stakeholder_invite_delivery(
            workspace_id=workspace_id,
            stakeholder_id=stakeholder_id,
            status=_DELIVERY_STATUS_FAILED,
            email=to_email,
            reason=reason,
            db=db,
        )
        return

    if sent:
        print(
            f"Sent stakeholder invite email to {to_email} "
            f"(workspace={workspace_id}, stakeholder={stakeholder_id})"
        )
        record_stakeholder_invite_delivery(
            workspace_id=workspace_id,
            stakeholder_id=stakeholder_id,
            status=_DELIVERY_STATUS_SENT,
            email=to_email,
            db=db,
        )
        return

    reason = "Email delivery is not configured"
    print(
        f"Stakeholder invite email FAILED "
        f"(workspace={workspace_id}, stakeholder={stakeholder_id}, "
        f"to={to_email}): {reason}"
    )
    record_stakeholder_invite_delivery(
        workspace_id=workspace_id,
        stakeholder_id=stakeholder_id,
        status=_DELIVERY_STATUS_FAILED,
        email=to_email,
        reason=reason,
        db=db,
    )


_STAKEHOLDER_EMAIL_SECRETS = [
    "RESEND_API_KEY",
    "SMTP_USERNAME",
    "SMTP_PASSWORD",
]


@firestore_fn.on_document_created(
    document="Workspaces/{workspaceId}/Stakeholders/{stakeholderId}",
    memory=options.MemoryOption.MB_256,
    secrets=_STAKEHOLDER_EMAIL_SECRETS,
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
    secrets=_STAKEHOLDER_EMAIL_SECRETS,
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
