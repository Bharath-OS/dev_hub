"""Workspace admins can load Google profile fields for responded stakeholders."""

from __future__ import annotations

from unittest import mock

import pytest

from stakeholder_profiles import list_stakeholder_profiles_handler


class _Snap:
    def __init__(self, data, exists=True):
        self._data = data
        self.exists = exists

    def to_dict(self):
        return self._data


def _request(*, uid="admin-uid", workspace_id="ws-1"):
    req = mock.MagicMock()
    req.auth = mock.MagicMock(uid=uid)
    req.data = {"workspaceId": workspace_id}
    return req


def test_rejects_signed_out_caller():
    req = mock.MagicMock()
    req.auth = None
    req.data = {"workspaceId": "ws-1"}
    with pytest.raises(Exception) as exc:
        list_stakeholder_profiles_handler(req)
    assert "unauthenticated" in str(exc.value).lower() or "UNAUTHENTICATED" in str(
        getattr(exc.value, "code", "")
    )


def test_returns_name_and_photo_for_accepted_and_rejected(monkeypatch):
    profiles = {
        "google-accepted": mock.Mock(
            display_name="Pat Accepted",
            photo_url="https://example.com/pat.png",
        ),
        "google-rejected": mock.Mock(
            display_name="Riley Rejected",
            photo_url="https://example.com/riley.png",
        ),
    }

    monkeypatch.setattr(
        "stakeholder_profiles._caller_is_workspace_admin",
        lambda uid, workspace_id: True,
    )
    monkeypatch.setattr(
        "stakeholder_profiles._responded_stakeholders",
        lambda workspace_id: [
            {
                "id": "stk-accepted",
                "status": "accepted",
                "linkedAuthUid": "google-accepted",
            },
            {
                "id": "stk-rejected",
                "status": "rejected",
                "linkedAuthUid": "google-rejected",
            },
            {
                "id": "stk-pending",
                "status": "pending",
                "linkedAuthUid": "",
            },
        ],
    )
    monkeypatch.setattr(
        "stakeholder_profiles._auth_profile",
        lambda uid: profiles.get(uid),
    )

    result = list_stakeholder_profiles_handler(_request())
    by_id = {item["stakeholderId"]: item for item in result["profiles"]}

    assert by_id["stk-accepted"]["displayName"] == "Pat Accepted"
    assert by_id["stk-accepted"]["photoUrl"] == "https://example.com/pat.png"
    assert by_id["stk-rejected"]["displayName"] == "Riley Rejected"
    assert "stk-pending" not in by_id


def test_non_admin_cannot_load_profiles(monkeypatch):
    monkeypatch.setattr(
        "stakeholder_profiles._caller_is_workspace_admin",
        lambda uid, workspace_id: False,
    )
    with pytest.raises(Exception):
        list_stakeholder_profiles_handler(_request())
