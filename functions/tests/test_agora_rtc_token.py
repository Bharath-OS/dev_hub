from __future__ import annotations

import pytest
from firebase_functions import https_fn

from agora_rtc_token import issue_agora_rtc_token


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