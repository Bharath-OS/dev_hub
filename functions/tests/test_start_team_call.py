from __future__ import annotations

from typing import Any
from unittest.mock import MagicMock

import pytest
from firebase_functions import https_fn

from start_team_call import issue_start_team_call


class _Auth:
    uid = "caller-firebase-uid"


class _Request:
    def __init__(self, data: dict[str, Any], auth: _Auth | None = None):
        self.data = data
        self.auth = auth


def _payload(**overrides: Any) -> dict[str, Any]:
    base = {
        "workspaceId": "ws-1",
        "teamId": "team-1",
        "calleeGithubId": "9999",
        "mediaType": "voice",
        "calleeDisplayName": "Peer User",
    }
    base.update(overrides)
    return base


def test_start_team_call_requires_auth():
    with pytest.raises(https_fn.HttpsError) as exc:
        issue_start_team_call(_Request(_payload()))
    assert exc.value.code == "unauthenticated"


def test_start_team_call_rejects_non_member(monkeypatch):
    monkeypatch.setattr("start_team_call._db", lambda: MagicMock())
    monkeypatch.setattr(
        "start_team_call._load_user_profile",
        lambda _db, _uid: {"githubId": 1111, "displayName": "Caller"},
    )
    monkeypatch.setattr("start_team_call._caller_is_workspace_member", lambda *_: False)

    result = issue_start_team_call(_Request(_payload(), auth=_Auth()))
    assert result == {
        "status": "error",
        "code": "not_a_member",
        "message": "You are not a member of this workspace.",
    }


def test_start_team_call_rejects_self_call(monkeypatch):
    monkeypatch.setattr("start_team_call._db", lambda: MagicMock())
    monkeypatch.setattr(
        "start_team_call._load_user_profile",
        lambda _db, _uid: {"githubId": 1111, "displayName": "Caller"},
    )
    monkeypatch.setattr("start_team_call._caller_is_workspace_member", lambda *_: True)
    monkeypatch.setattr("start_team_call._caller_can_initiate_call", lambda *_: True)

    result = issue_start_team_call(
        _Request(_payload(calleeGithubId="1111"), auth=_Auth()),
    )
    assert result["status"] == "error"
    assert result["code"] == "self_call"


def test_start_team_call_callee_not_on_app(monkeypatch):
    monkeypatch.setattr("start_team_call._db", lambda: MagicMock())
    monkeypatch.setattr(
        "start_team_call._load_user_profile",
        lambda _db, _uid: {"githubId": 1111, "displayName": "Caller"},
    )
    monkeypatch.setattr("start_team_call._caller_is_workspace_member", lambda *_: True)
    monkeypatch.setattr("start_team_call._caller_can_initiate_call", lambda *_: True)
    monkeypatch.setattr("start_team_call._callee_on_team", lambda *_: True)
    monkeypatch.setattr("start_team_call._firebase_uid_for_github_id", lambda *_: None)

    result = issue_start_team_call(_Request(_payload(), auth=_Auth()))
    assert result == {"status": "no_invitees_on_app"}


def test_start_team_call_success_creates_call_doc(monkeypatch):
    monkeypatch.setattr(
        "start_team_call._load_user_profile",
        lambda _db, _uid: {
            "githubId": 1111,
            "displayName": "Caller",
            "githubUsername": "caller",
        },
    )
    monkeypatch.setattr("start_team_call._caller_is_workspace_member", lambda *_: True)
    monkeypatch.setattr("start_team_call._caller_can_initiate_call", lambda *_: True)
    monkeypatch.setattr("start_team_call._callee_on_team", lambda *_: True)
    monkeypatch.setattr(
        "start_team_call._firebase_uid_for_github_id",
        lambda _db, gid: "callee-firebase-uid" if gid == 9999 else None,
    )

    stored: dict[str, Any] = {}

    call_doc = MagicMock()
    call_doc.id = "call-abc"
    call_doc.set = lambda data: stored.update(data)

    calls_col = MagicMock()
    calls_col.document.return_value = call_doc

    team_doc = MagicMock()
    team_doc.collection.return_value = calls_col

    ws_doc = MagicMock()
    ws_doc.collection.return_value.document.return_value = team_doc

    db = MagicMock()
    db.collection.return_value.document.return_value = ws_doc
    monkeypatch.setattr("start_team_call._db", lambda: db)

    result = issue_start_team_call(_Request(_payload(), auth=_Auth()))
    assert result["status"] == "ok"
    assert result["callId"] == "call-abc"
    assert result["calleeUid"] == "callee-firebase-uid"
    assert result["callerUid"] == "caller-firebase-uid"
    assert stored["status"] == "ringing"
    assert stored["calleeUid"] == "callee-firebase-uid"
    assert stored["inviteeUids"] == ["callee-firebase-uid"]


def test_start_team_call_rejects_regular_member(monkeypatch):
    monkeypatch.setattr("start_team_call._db", lambda: MagicMock())
    monkeypatch.setattr(
        "start_team_call._load_user_profile",
        lambda _db, _uid: {"githubId": 1111, "displayName": "Caller"},
    )
    monkeypatch.setattr("start_team_call._caller_is_workspace_member", lambda *_: True)
    monkeypatch.setattr("start_team_call._caller_can_initiate_call", lambda *_: False)

    result = issue_start_team_call(_Request(_payload(), auth=_Auth()))
    assert result["status"] == "error"
    assert result["code"] == "not_authorized"