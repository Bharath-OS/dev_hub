from __future__ import annotations

from unittest.mock import MagicMock, patch

import pytest

from stakeholder_invites import (
    _deliver_stakeholder_invite_email,
    build_stakeholder_invite_email,
    should_send_stakeholder_invite_email,
    stakeholder_invite_url,
    send_stakeholder_invite_via_resend,
)


def test_stakeholder_invite_url_template():
    url = stakeholder_invite_url(
        workspace_id="ws1",
        stakeholder_id="stk9",
        invite_token="tok_abc",
        portal_base="https://devhub-stakeholders.web.app",
    )
    assert url == (
        "https://devhub-stakeholders.web.app/invite?"
        "workspaceId=ws1&inviteId=stk9&token=tok_abc"
    )


def test_should_send_on_create_pending():
    assert should_send_stakeholder_invite_email(None, {"status": "pending"})


def test_should_not_send_on_create_non_pending():
    assert not should_send_stakeholder_invite_email(None, {"status": "accepted"})


def test_should_send_on_reinvite_from_rejected():
    before = {"status": "rejected", "lastNotifiedAt": None}
    after = {"status": "pending", "lastNotifiedAt": None}
    assert should_send_stakeholder_invite_email(before, after)


def test_should_send_when_last_notified_changes():
    before = {"status": "pending", "lastNotifiedAt": "t1"}
    after = {"status": "pending", "lastNotifiedAt": "t2"}
    assert should_send_stakeholder_invite_email(before, after)


def test_should_not_send_pending_unrelated_update():
    before = {"status": "pending", "email": "a@b.com"}
    after = {"status": "pending", "email": "a@b.com"}
    assert not should_send_stakeholder_invite_email(before, after)


def test_build_email_includes_cta():
    payload = build_stakeholder_invite_email(
        to_email="Pat@Example.com",
        workspace_name="Alpha",
        inviter_label="Jordan",
        invite_url="https://example.com/invite?x=1",
    )
    assert payload["to"] == "pat@example.com"
    assert "Alpha" in payload["subject"]
    assert "Jordan" in payload["subject"]
    assert "https://example.com/invite?x=1" in payload["html"]


@patch("stakeholder_invites.requests.post")
def test_resend_api_success(mock_post: MagicMock):
    mock_post.return_value = MagicMock(status_code=200, text="{}")
    send_stakeholder_invite_via_resend(
        api_key="re_test",
        from_email="from@test.com",
        to_email="to@test.com",
        subject="Hi",
        html="<p>Hi</p>",
        text="Hi",
    )
    mock_post.assert_called_once()
    _, kwargs = mock_post.call_args
    assert kwargs["headers"]["Authorization"] == "Bearer re_test"
    assert kwargs["json"]["to"] == ["to@test.com"]


def test_resend_api_missing_key():
    with pytest.raises(RuntimeError, match="RESEND_API_KEY"):
        send_stakeholder_invite_via_resend(
            api_key="",
            from_email="from@test.com",
            to_email="to@test.com",
            subject="Hi",
            html="<p>Hi</p>",
            text="Hi",
        )


@patch("stakeholder_invites.record_stakeholder_invite_delivery")
@patch("stakeholder_invites.send_stakeholder_invite_email")
def test_deliver_skips_missing_token(mock_send: MagicMock, mock_record: MagicMock):
    _deliver_stakeholder_invite_email(
        workspace_id="ws",
        stakeholder_id="id",
        data={"status": "pending", "email": "a@b.com", "inviteToken": ""},
        db=MagicMock(),
    )
    mock_send.assert_not_called()
    assert mock_record.call_args.kwargs["status"] == "failed"


@patch("stakeholder_invites.record_stakeholder_invite_delivery")
@patch("stakeholder_invites.send_stakeholder_invite_email", return_value=True)
def test_deliver_calls_transport(mock_send: MagicMock, mock_record: MagicMock):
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
    assert any(c.kwargs["status"] == "sent" for c in mock_record.call_args_list)
    assert "Alpha" in mock_send.call_args.kwargs["subject"]
