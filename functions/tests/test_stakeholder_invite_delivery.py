from __future__ import annotations

from unittest.mock import MagicMock, patch

import pytest

from stakeholder_invites import (
    _deliver_stakeholder_invite_email,
    _delivery_reason_parts,
    _short_delivery_reason,
    record_stakeholder_invite_delivery,
)


def test_short_delivery_reason_strips_secrets():
    assert "password" not in _short_delivery_reason(
        "SMTP login failed password=super-secret"
    ).lower()
    assert _short_delivery_reason("SMTP authentication failed") == (
        "Email authentication failed"
    )


def test_delivery_reason_parts_never_returns_raw_text():
    code, friendly = _delivery_reason_parts(
        RuntimeError("weird internal dump id=abc-999 password=x")
    )
    assert code == "unknown"
    assert friendly == "Email send failed"
    assert "password" not in friendly.lower()
    assert "abc-999" not in friendly

    code, friendly = _delivery_reason_parts("SMTP authentication failed")
    assert code == "smtp_auth_failed"
    assert friendly == "Email authentication failed"


def test_record_stakeholder_invite_delivery_writes_separate_collection():
    db = MagicMock()
    doc = MagicMock()
    db.collection.return_value.document.return_value.collection.return_value.document.return_value = (
        doc
    )

    record_stakeholder_invite_delivery(
        workspace_id="ws1",
        stakeholder_id="stk9",
        status="sent",
        email="Pat@Example.com",
        db=db,
    )

    db.collection.assert_called_with("Workspaces")
    db.collection.return_value.document.assert_called_with("ws1")
    (
        db.collection.return_value.document.return_value.collection.assert_called_with(
            "StakeholderInviteDeliveries"
        )
    )
    (
        db.collection.return_value.document.return_value.collection.return_value.document.assert_called_with(
            "stk9"
        )
    )
    args, kwargs = doc.set.call_args
    payload = args[0]
    assert payload["status"] == "sent"
    assert payload["email"] == "pat@example.com"
    assert "updatedAt" in payload
    assert payload.get("reason") is None
    assert payload.get("reasonCode") is None
    assert kwargs.get("merge") is True


@patch("stakeholder_invites.send_stakeholder_invite_email", return_value=True)
@patch(
    "stakeholder_invites.record_stakeholder_invite_delivery",
    side_effect=[False, True],
)
def test_deliver_still_sends_when_initial_record_fails(
    mock_record: MagicMock, mock_send: MagicMock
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
    assert mock_record.call_count >= 2


@patch("stakeholder_invites.send_stakeholder_invite_email", return_value=True)
@patch("stakeholder_invites.record_stakeholder_invite_delivery")
def test_deliver_records_sent_on_success(mock_record: MagicMock, mock_send: MagicMock):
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

    statuses = [c.kwargs["status"] for c in mock_record.call_args_list]
    assert statuses == ["sending", "sent"]
    mock_send.assert_called_once()


@patch(
    "stakeholder_invites.send_stakeholder_invite_email",
    side_effect=RuntimeError("SMTP authentication failed"),
)
@patch("stakeholder_invites.record_stakeholder_invite_delivery")
def test_deliver_records_failed_on_smtp_error(
    mock_record: MagicMock, mock_send: MagicMock
):
    _deliver_stakeholder_invite_email(
        workspace_id="ws1",
        stakeholder_id="stk",
        data={
            "status": "pending",
            "email": "a@b.com",
            "inviteToken": "secret",
            "workspaceName": "Alpha",
            "invitedBy": {"firebaseUid": "u1"},
        },
        db=MagicMock(),
    )

    statuses = [c.kwargs["status"] for c in mock_record.call_args_list]
    assert statuses == ["sending", "failed"]
    failed = mock_record.call_args_list[-1].kwargs
    assert failed["reason"] == "Email authentication failed"
    assert "password" not in str(failed).lower()


def test_record_stores_reason_code_with_friendly_reason():
    db = MagicMock()
    doc = MagicMock()
    db.collection.return_value.document.return_value.collection.return_value.document.return_value = (
        doc
    )

    record_stakeholder_invite_delivery(
        workspace_id="ws1",
        stakeholder_id="stk9",
        status="failed",
        email="a@b.com",
        reason=RuntimeError("connection refused by peer"),
        db=db,
    )

    payload = doc.set.call_args.args[0]
    assert payload["reason"] == "Could not connect to email provider"
    assert payload["reasonCode"] == "connection_failed"


@patch("stakeholder_invites.send_stakeholder_invite_email", return_value=False)
@patch("stakeholder_invites.record_stakeholder_invite_delivery")
def test_deliver_records_failed_when_transport_missing(
    mock_record: MagicMock, mock_send: MagicMock
):
    _deliver_stakeholder_invite_email(
        workspace_id="ws1",
        stakeholder_id="stk",
        data={
            "status": "pending",
            "email": "a@b.com",
            "inviteToken": "secret",
            "workspaceName": "Alpha",
        },
        db=MagicMock(),
    )

    failed = mock_record.call_args_list[-1].kwargs
    assert failed["status"] == "failed"
    assert "not configured" in failed["reason"].lower()


@patch("stakeholder_invites.send_stakeholder_invite_email")
@patch("stakeholder_invites.record_stakeholder_invite_delivery")
def test_deliver_missing_token_records_failed_without_send(
    mock_record: MagicMock, mock_send: MagicMock
):
    _deliver_stakeholder_invite_email(
        workspace_id="ws",
        stakeholder_id="id",
        data={"status": "pending", "email": "a@b.com", "inviteToken": ""},
        db=MagicMock(),
    )
    mock_send.assert_not_called()
    assert mock_record.call_args.kwargs["status"] == "failed"
