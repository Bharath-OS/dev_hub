from __future__ import annotations

import hashlib
import hmac
import json
from typing import Any

import pytest

from github_webhook.application.webhook_processor import GitHubWebhookProcessor
from github_webhook.data.memory_chat_store import InMemoryChatStore
from github_webhook.data.memory_task_store import InMemoryTaskStore


class _FakeDb:
    def __init__(self) -> None:
        self.workspaces: dict[str, dict[str, Any]] = {
            "ws1": {
                "githubAppInstallation": {"installationId": 99},
            }
        }
        self.team_patches: list[dict[str, Any]] = []

    def collection(self, name: str) -> Any:
        assert name == "Workspaces"
        return self

    def document(self, workspace_id: str) -> Any:
        outer = self

        class _WsDoc:
            def get(self) -> Any:
                class _Snap:
                    exists = workspace_id in outer.workspaces

                    def to_dict(self) -> dict[str, Any]:
                        return outer.workspaces.get(workspace_id, {})

                return _Snap()

            def set(self, data: dict[str, Any], merge: bool = False) -> None:
                current = outer.workspaces.setdefault(workspace_id, {})
                if merge:
                    if "githubAppInstallation" in data:
                        inst = current.setdefault("githubAppInstallation", {})
                        inst.update(data["githubAppInstallation"])
                    current.update(data)
                else:
                    outer.workspaces[workspace_id] = data

            def collection(self, sub: str) -> Any:
                return _TeamsCol(outer, workspace_id)

        return _WsDoc()

    def where(self, field: str, _op: str, value: Any) -> Any:
        self._where_field = field
        self._where_value = value
        return self

    def limit(self, *_args: Any, **_kwargs: Any) -> Any:
        return self

    def stream(self) -> list[Any]:
        if getattr(self, "_where_field", None) == "githubAppInstallation.installationId":
            want = self._where_value
            out = []
            for ws_id, data in self.workspaces.items():
                inst = data.get("githubAppInstallation") or {}
                if inst.get("installationId") == want:
                    out.append(_WsSnap(ws_id, data))
            return out
        return []


class _WsSnap:
    def __init__(self, doc_id: str, data: dict[str, Any]) -> None:
        self.id = doc_id
        self._data = data

    def to_dict(self) -> dict[str, Any]:
        return self._data


class _TeamsCol:
    def __init__(self, db: _FakeDb, workspace_id: str) -> None:
        self._db = db
        self._workspace_id = workspace_id

    def stream(self) -> list[Any]:
        return []

    def document(self, team_id: str) -> Any:
        outer = self

        class _TeamDoc:
            def set(self, data: dict[str, Any], merge: bool = False) -> None:
                outer._db.team_patches.append(
                    {
                        "workspaceId": outer._workspace_id,
                        "teamId": team_id,
                        "data": data,
                    }
                )

        return _TeamDoc()


def _sign(body: bytes, secret: str) -> str:
    digest = hmac.new(secret.encode(), body, hashlib.sha256).hexdigest()
    return f"sha256={digest}"


def test_processor_handles_installation_deleted(monkeypatch: pytest.MonkeyPatch) -> None:
    db = _FakeDb()
    store = InMemoryTaskStore()
    processor = GitHubWebhookProcessor(
        store=store,
        chat_store=InMemoryChatStore(),
        webhook_secret="secret",
    )
    processor._db = db

    payload = {
        "action": "deleted",
        "installation": {"id": 99, "account": {"login": "acme", "type": "Organization"}},
    }
    body = json.dumps(payload).encode()
    result = processor.handle_delivery(
        event="installation",
        payload=payload,
        raw_body=body,
        signature_header=_sign(body, "secret"),
    )
    assert result["ok"] is True
    assert result["action"] == "deleted"
    status = db.workspaces["ws1"]["githubAppInstallation"]["status"]
    assert status == "disconnected"


def test_find_teams_matches_repo_id() -> None:
    store = InMemoryTaskStore()
    store.seed_team("ws1", "team1", "acme/renamed", repo_id=12345)
    teams = store.find_teams_for_repo("acme/old-name", repo_id=12345)
    assert teams == [("ws1", "team1")]