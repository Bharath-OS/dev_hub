from __future__ import annotations

import pytest
from firebase_functions import https_fn

from agora_rtc_token import issue_agora_rtc_token
from agora_uid import agora_uid_from_firebase_auth


class _Auth:
    uid = "user-1"


class _Request:
    def __init__(self, data, auth=None):
        self.data = data
        self.auth = auth


def test_agora_rtc_token_requires_auth():
    with pytest.raises(https_fn.HttpsError) as exc:
        issue_agora_rtc_token(_Request({"channelName": "ch", "uid": 1}))
    assert exc.value.code == "unauthenticated"


def test_agora_rtc_token_missing_env(monkeypatch):
    monkeypatch.delenv("AGORA_APP_ID", raising=False)
    monkeypatch.delenv("AGORA_APP_CERTIFICATE", raising=False)
    with pytest.raises(https_fn.HttpsError) as exc:
        issue_agora_rtc_token(
            _Request({"channelName": "ch", "uid": 1}, auth=_Auth()),
        )
    assert exc.value.code == "failed-precondition"


def test_agora_rtc_token_derives_uid_from_auth(monkeypatch):
    monkeypatch.setenv("AGORA_APP_ID", "app")
    monkeypatch.setenv("AGORA_APP_CERTIFICATE", "cert")

    def _fake_build(app_id, app_certificate, channel_name, uid, role, privilege_expire):
        assert uid == agora_uid_from_firebase_auth("user-1")
        return "tok"

    monkeypatch.setattr(
        "agora_token_builder.RtcTokenBuilder.buildTokenWithUid",
        _fake_build,
        raising=False,
    )

    # Import path used inside _build_rtc_token
    import agora_rtc_token as mod

    monkeypatch.setattr(
        mod,
        "_build_rtc_token",
        lambda app_id, app_certificate, channel_name, uid, expire_seconds=3600: (
            f"tok-{uid}"
        ),
    )

    result = issue_agora_rtc_token(
        _Request(
            # Legacy clients may still send a Firebase string uid.
            {"channelName": "ch", "uid": "user-1"},
            auth=_Auth(),
        ),
    )
    expected = agora_uid_from_firebase_auth("user-1")
    assert result["uid"] == expected
    assert result["token"] == f"tok-{expected}"
    assert result["appId"] == "app"



def test_agora_rtc_token_builds_a_real_token(monkeypatch):
    app_id = "970CA35de60c44645bbae8a215061b33"
    monkeypatch.setenv("AGORA_APP_ID", app_id)
    monkeypatch.setenv("AGORA_APP_CERTIFICATE", "5CFd2fd1755d40ecb72977518be15d3b")

    result = issue_agora_rtc_token(_Request({"channelName": "ch"}, auth=_Auth()))

    assert result["token"].startswith(f"006{app_id}")
    assert result["appId"] == app_id
