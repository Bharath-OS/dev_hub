from __future__ import annotations

import os

import pytest

from github_app.state_token import sign_setup_state, verify_setup_state


@pytest.fixture(autouse=True)
def _state_secret(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("GITHUB_APP_STATE_SECRET", "unit-test-state-secret")


def test_sign_and_verify_roundtrip() -> None:
    state = sign_setup_state(workspace_id="ws-abc")
    assert verify_setup_state(state) == "ws-abc"


def test_rejects_tampered_signature() -> None:
    state = sign_setup_state(workspace_id="ws-abc")
    body, _sig = state.rsplit(".", 1)
    assert verify_setup_state(f"{body}.deadbeef") is None


def test_rejects_expired_state(monkeypatch: pytest.MonkeyPatch) -> None:
    state = sign_setup_state(workspace_id="ws-abc", ttl_seconds=-10)
    assert verify_setup_state(state) is None