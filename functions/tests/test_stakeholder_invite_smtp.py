"""SMTP stakeholder invite email sender (TDD)."""

from __future__ import annotations

import logging
from email.message import EmailMessage
from unittest.mock import MagicMock, patch

import pytest

from stakeholder_invites import (
    _deliver_stakeholder_invite_email,
    resolve_stakeholder_invite_from_email,
    select_stakeholder_invite_transport,
    send_stakeholder_invite_email,
    send_stakeholder_invite_via_smtp,
)


def test_select_smtp_when_username_and_password_set(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv("SMTP_USERNAME", "sender@gmail.com")
    monkeypatch.setenv("SMTP_PASSWORD", "app-pass-secret")
    monkeypatch.setenv("RESEND_API_KEY", "re_also_set")
    assert select_stakeholder_invite_transport() == "smtp"


def test_select_resend_when_smtp_missing_but_resend_configured(
    monkeypatch: pytest.MonkeyPatch,
):
    monkeypatch.delenv("SMTP_USERNAME", raising=False)
    monkeypatch.delenv("SMTP_PASSWORD", raising=False)
    monkeypatch.setenv("RESEND_API_KEY", "re_test")
    assert select_stakeholder_invite_transport() == "resend"


def test_select_none_when_no_transport_configured(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.delenv("SMTP_USERNAME", raising=False)
    monkeypatch.delenv("SMTP_PASSWORD", raising=False)
    monkeypatch.delenv("RESEND_API_KEY", raising=False)
    assert select_stakeholder_invite_transport() is None


def test_select_resend_when_smtp_username_only(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv("SMTP_USERNAME", "sender@gmail.com")
    monkeypatch.delenv("SMTP_PASSWORD", raising=False)
    monkeypatch.setenv("RESEND_API_KEY", "re_test")
    assert select_stakeholder_invite_transport() == "resend"


def test_from_email_defaults_to_smtp_username_with_display_name(
    monkeypatch: pytest.MonkeyPatch,
):
    monkeypatch.delenv("STAKEHOLDER_INVITE_FROM_EMAIL", raising=False)
    assert (
        resolve_stakeholder_invite_from_email(smtp_username="sender@gmail.com")
        == "Dev Hub <sender@gmail.com>"
    )


def test_from_email_uses_explicit_env(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv(
        "STAKEHOLDER_INVITE_FROM_EMAIL", "Custom Name <custom@example.com>"
    )
    assert (
        resolve_stakeholder_invite_from_email(smtp_username="sender@gmail.com")
        == "Custom Name <custom@example.com>"
    )


@patch("stakeholder_invites.smtplib.SMTP")
def test_smtp_success_starttls_login_send_message(mock_smtp_cls: MagicMock):
    mock_smtp = MagicMock()
    mock_smtp_cls.return_value.__enter__.return_value = mock_smtp
    mock_smtp_cls.return_value.__exit__.return_value = False

    send_stakeholder_invite_via_smtp(
        host="smtp.gmail.com",
        port=587,
        username="sender@gmail.com",
        password="app-pass-secret",
        from_email="Dev Hub <sender@gmail.com>",
        to_email="invitee@example.com",
        subject="You are invited",
        html="<p>Hi</p>",
        text="Hi",
    )

    mock_smtp_cls.assert_called_once_with("smtp.gmail.com", 587, timeout=30)
    mock_smtp.starttls.assert_called_once()
    mock_smtp.login.assert_called_once_with("sender@gmail.com", "app-pass-secret")
    mock_smtp.send_message.assert_called_once()
    message = mock_smtp.send_message.call_args.args[0]
    assert isinstance(message, EmailMessage)
    assert message["From"] == "Dev Hub <sender@gmail.com>"
    assert message["To"] == "invitee@example.com"
    assert message["Subject"] == "You are invited"
    assert "Hi" in message.get_body(preferencelist=("plain",)).get_content()


@patch("stakeholder_invites.smtplib.SMTP")
def test_smtp_auth_failure_raises_without_password(
    mock_smtp_cls: MagicMock, caplog: pytest.LogCaptureFixture
):
    mock_smtp = MagicMock()
    mock_smtp_cls.return_value.__enter__.return_value = mock_smtp
    mock_smtp_cls.return_value.__exit__.return_value = False
    mock_smtp.login.side_effect = Exception(
        "535 5.7.8 Username and Password not accepted: app-pass-secret"
    )

    with caplog.at_level(logging.ERROR):
        with pytest.raises(RuntimeError, match="SMTP authentication failed"):
            send_stakeholder_invite_via_smtp(
                host="smtp.gmail.com",
                port=587,
                username="sender@gmail.com",
                password="app-pass-secret",
                from_email="Dev Hub <sender@gmail.com>",
                to_email="invitee@example.com",
                subject="You are invited",
                html="<p>Hi</p>",
                text="Hi",
            )

    for record in caplog.records:
        assert "app-pass-secret" not in record.getMessage()
    # Raised message must also never echo the password.
    try:
        send_stakeholder_invite_via_smtp(
            host="smtp.gmail.com",
            port=587,
            username="sender@gmail.com",
            password="app-pass-secret",
            from_email="Dev Hub <sender@gmail.com>",
            to_email="invitee@example.com",
            subject="You are invited",
            html="<p>Hi</p>",
            text="Hi",
        )
    except RuntimeError as exc:
        assert "app-pass-secret" not in str(exc)


@patch("stakeholder_invites.smtplib.SMTP")
def test_smtp_connection_timeout_raises_cleanly(mock_smtp_cls: MagicMock):
    mock_smtp_cls.side_effect = TimeoutError("timed out")

    with pytest.raises(RuntimeError, match="SMTP connection failed"):
        send_stakeholder_invite_via_smtp(
            host="smtp.gmail.com",
            port=587,
            username="sender@gmail.com",
            password="app-pass-secret",
            from_email="Dev Hub <sender@gmail.com>",
            to_email="invitee@example.com",
            subject="You are invited",
            html="<p>Hi</p>",
            text="Hi",
        )


def test_smtp_missing_credentials_raises():
    with pytest.raises(RuntimeError, match="SMTP_USERNAME|SMTP_PASSWORD"):
        send_stakeholder_invite_via_smtp(
            host="smtp.gmail.com",
            port=587,
            username="",
            password="",
            from_email="Dev Hub <x@y.com>",
            to_email="invitee@example.com",
            subject="You are invited",
            html="<p>Hi</p>",
            text="Hi",
        )


@patch("stakeholder_invites.send_stakeholder_invite_via_resend")
@patch("stakeholder_invites.send_stakeholder_invite_via_smtp")
def test_dispatch_prefers_smtp(
    mock_smtp: MagicMock,
    mock_resend: MagicMock,
    monkeypatch: pytest.MonkeyPatch,
):
    monkeypatch.setenv("SMTP_USERNAME", "sender@gmail.com")
    monkeypatch.setenv("SMTP_PASSWORD", "app-pass-secret")
    monkeypatch.setenv("RESEND_API_KEY", "re_test")
    monkeypatch.delenv("STAKEHOLDER_INVITE_FROM_EMAIL", raising=False)

    send_stakeholder_invite_email(
        to_email="invitee@example.com",
        subject="Subj",
        html="<p>x</p>",
        text="x",
    )

    mock_smtp.assert_called_once()
    mock_resend.assert_not_called()
    assert mock_smtp.call_args.kwargs["from_email"] == "Dev Hub <sender@gmail.com>"
    assert mock_smtp.call_args.kwargs["username"] == "sender@gmail.com"
    assert mock_smtp.call_args.kwargs["password"] == "app-pass-secret"
    assert mock_smtp.call_args.kwargs["host"] == "smtp.gmail.com"
    assert mock_smtp.call_args.kwargs["port"] == 587


@patch("stakeholder_invites.send_stakeholder_invite_via_resend")
@patch("stakeholder_invites.send_stakeholder_invite_via_smtp")
def test_dispatch_falls_back_to_resend(
    mock_smtp: MagicMock,
    mock_resend: MagicMock,
    monkeypatch: pytest.MonkeyPatch,
):
    monkeypatch.delenv("SMTP_USERNAME", raising=False)
    monkeypatch.delenv("SMTP_PASSWORD", raising=False)
    monkeypatch.setenv("RESEND_API_KEY", "re_test")
    monkeypatch.setenv(
        "STAKEHOLDER_INVITE_FROM_EMAIL",
        "DevHub Stakeholders <invites@devhub-stakeholders.web.app>",
    )

    send_stakeholder_invite_email(
        to_email="invitee@example.com",
        subject="Subj",
        html="<p>x</p>",
        text="x",
    )

    mock_smtp.assert_not_called()
    mock_resend.assert_called_once()
    assert mock_resend.call_args.kwargs["api_key"] == "re_test"


@patch("stakeholder_invites.send_stakeholder_invite_via_resend")
@patch("stakeholder_invites.send_stakeholder_invite_via_smtp")
def test_dispatch_logs_and_skips_when_unconfigured(
    mock_smtp: MagicMock,
    mock_resend: MagicMock,
    monkeypatch: pytest.MonkeyPatch,
    capsys: pytest.CaptureFixture[str],
):
    monkeypatch.delenv("SMTP_USERNAME", raising=False)
    monkeypatch.delenv("SMTP_PASSWORD", raising=False)
    monkeypatch.delenv("RESEND_API_KEY", raising=False)

    send_stakeholder_invite_email(
        to_email="invitee@example.com",
        subject="Subj",
        html="<p>x</p>",
        text="x",
    )

    mock_smtp.assert_not_called()
    mock_resend.assert_not_called()
    captured = capsys.readouterr().out
    assert "not configured" in captured.lower() or "no email transport" in captured.lower()


@patch("stakeholder_invites.record_stakeholder_invite_delivery")
@patch("stakeholder_invites.send_stakeholder_invite_email", return_value=True)
def test_deliver_uses_transport_abstraction(
    mock_send: MagicMock, mock_record: MagicMock
):
    _deliver_stakeholder_invite_email(
        workspace_id="ws1",
        stakeholder_id="stk",
        data={
            "status": "pending",
            "email": "a@b.com",
            "inviteToken": "secret",
            "workspaceName": "Alpha",
            "invitedBy": {"firebaseUid": "u1", "displayName": "Jordan"},
        },
        db=MagicMock(),
    )
    mock_send.assert_called_once()
    assert mock_send.call_args.kwargs["to_email"] == "a@b.com"
    assert "Alpha" in mock_send.call_args.kwargs["subject"]
    assert "secret" in mock_send.call_args.kwargs["html"]
    assert any(c.kwargs["status"] == "sent" for c in mock_record.call_args_list)
