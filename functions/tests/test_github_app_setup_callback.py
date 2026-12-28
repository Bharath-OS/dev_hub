"""setup_callback must put short error CODEs in redirects, never raw exceptions."""

from __future__ import annotations

from types import SimpleNamespace
from typing import Any
from unittest.mock import MagicMock, patch

import pytest

from github_app.setup_callback import (
    ERROR_MISSING_INSTALLATION,
    ERROR_SETUP_FAILED,
    handle_setup_callback,
)
from github_app.state_token import sign_setup_state


@pytest.fixture(autouse=True)
def _state_secret(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("GITHUB_APP_STATE_SECRET", "unit-test-state-secret")
    monkeypatch.setenv(
        "GITHUB_APP_SETUP_REDIRECT_URL", "https://example.com/app"
    )


def _req(**args: str) -> Any:
    return SimpleNamespace(args=args)


def _workspace_exists_db() -> MagicMock:
    db = MagicMock()
    snap = MagicMock()
    snap.exists = True
    db.collection.return_value.document.return_value.get.return_value = snap
    return db


def test_missing_installation_redirects_with_short_code() -> None:
    state = sign_setup_state(workspace_id="ws-1")
    with patch("github_app.setup_callback.firestore") as firestore_mod:
        firestore_mod.client.return_value = _workspace_exists_db()
        response = handle_setup_callback(_req(state=state))

    assert response.status_code == 302
    location = response.headers["Location"]
    assert f"error={ERROR_MISSING_INSTALLATION}" in location
    assert "Exception" not in location
    assert "traceback" not in location.lower()


def test_setup_failure_redirects_with_code_not_raw_exception(
    caplog: pytest.LogCaptureFixture,
) -> None:
    state = sign_setup_state(workspace_id="ws-1")
    with (
        patch("github_app.setup_callback.firestore") as firestore_mod,
        patch(
            "github_app.setup_callback.gh_client.get_installation",
            side_effect=RuntimeError("boom secret-installation-token"),
        ),
        caplog.at_level("ERROR"),
    ):
        firestore_mod.client.return_value = _workspace_exists_db()
        response = handle_setup_callback(
            _req(state=state, installation_id="42")
        )

    assert response.status_code == 302
    location = response.headers["Location"]
    assert f"error={ERROR_SETUP_FAILED}" in location
    assert "boom" not in location
    assert "secret-installation-token" not in location
    assert "RuntimeError" not in location
    assert any("setup callback failed" in r.message.lower() for r in caplog.records)
