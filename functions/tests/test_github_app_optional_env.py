"""GitHub App optional env vars must not be Firebase Secret Manager bindings."""

from __future__ import annotations

import ast
from pathlib import Path

import pytest

from github_app.setup_callback import _redirect_base
from github_app.state_token import sign_setup_state, verify_setup_state

_OPTIONAL_ENV_ONLY = frozenset(
    {"GITHUB_APP_STATE_SECRET", "GITHUB_APP_SETUP_REDIRECT_URL"}
)
_FUNCTIONS_ROOT = Path(__file__).resolve().parents[1]


def _collect_declared_secrets(py_path: Path) -> list[tuple[int, str]]:
    """Return (line, secret_name) for every entry in a secrets=[...] decorator kw."""
    source = py_path.read_text(encoding="utf-8")
    tree = ast.parse(source, filename=str(py_path))
    found: list[tuple[int, str]] = []

    for node in ast.walk(tree):
        if not isinstance(node, ast.Call):
            continue
        for keyword in node.keywords:
            if keyword.arg != "secrets":
                continue
            if not isinstance(keyword.value, ast.List):
                continue
            for elt in keyword.value.elts:
                if isinstance(elt, ast.Constant) and isinstance(elt.value, str):
                    found.append((elt.lineno, elt.value))

    return found


def _all_function_py_files() -> list[Path]:
    files = [_FUNCTIONS_ROOT / "main.py"]
    files.extend(sorted(_FUNCTIONS_ROOT.glob("**/*.py")))
    # Deduplicate while preserving order
    seen: set[Path] = set()
    unique: list[Path] = []
    for path in files:
        if path in seen or "tests" in path.parts:
            continue
        seen.add(path)
        unique.append(path)
    return unique


def test_optional_github_app_vars_not_in_function_secrets_lists() -> None:
    violations: list[str] = []
    for py_path in _all_function_py_files():
        for lineno, name in _collect_declared_secrets(py_path):
            if name in _OPTIONAL_ENV_ONLY:
                rel = py_path.relative_to(_FUNCTIONS_ROOT)
                violations.append(f"{rel}:{lineno} declares secret {name!r}")
    assert not violations, "Optional env vars must not be in secrets=[...]:\n" + "\n".join(
        violations
    )


def test_state_secret_falls_back_to_webhook_secret_when_state_secret_missing(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.delenv("GITHUB_APP_STATE_SECRET", raising=False)
    monkeypatch.setenv("GITHUB_WEBHOOK_SECRET", "webhook-only-secret")
    state = sign_setup_state(workspace_id="ws-fallback")
    assert verify_setup_state(state) == "ws-fallback"


def test_state_secret_falls_back_when_state_secret_empty(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("GITHUB_APP_STATE_SECRET", "")
    monkeypatch.setenv("GITHUB_WEBHOOK_SECRET", "webhook-only-secret")
    state = sign_setup_state(workspace_id="ws-empty")
    assert verify_setup_state(state) == "ws-empty"


def test_setup_redirect_url_defaults_when_unset(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.delenv("GITHUB_APP_SETUP_REDIRECT_URL", raising=False)
    assert _redirect_base() == "devhub://github-app"


def test_setup_redirect_url_defaults_when_empty(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("GITHUB_APP_SETUP_REDIRECT_URL", "")
    assert _redirect_base() == "devhub://github-app"


def test_setup_redirect_url_trims_trailing_slash(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("GITHUB_APP_SETUP_REDIRECT_URL", "https://example.com/app/")
    assert _redirect_base() == "https://example.com/app"