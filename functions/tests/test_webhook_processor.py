from __future__ import annotations

import hashlib
import hmac
import json

from conftest import load_fixture

from github_webhook.application.webhook_processor import GitHubWebhookProcessor
from github_webhook.data.memory_chat_store import InMemoryChatStore
from github_webhook.data.memory_task_store import InMemoryTaskStore


def _sign(body: bytes, secret: str) -> str:
    digest = hmac.new(secret.encode(), body, hashlib.sha256).hexdigest()
    return f"sha256={digest}"


def test_processor_updates_task_on_pr_opened():
    store = InMemoryTaskStore()
    store.seed_team("ws1", "team1", "acme/app")
    store.seed_task("ws1", "team1", "42", {"state": "open", "title": "Bug"})

    chat = InMemoryChatStore()
    processor = GitHubWebhookProcessor(
        store=store,
        chat_store=chat,
        webhook_secret="secret",
    )
    payload = load_fixture("pr_opened.json")
    body = json.dumps(payload).encode()
    result = processor.handle_delivery(
        event="pull_request",
        payload=payload,
        raw_body=body,
        signature_header=_sign(body, "secret"),
    )

    assert result["ok"] is True
    assert result["updated"] == 1
    task = store.get_task("ws1", "team1", "42")
    assert task["state"] == "in_progress"
    assert task["linked_pr"]["number"] == 99
    assert len(store.activities("ws1", "team1", "42")) == 1
    assert len(chat.messages) == 1
    assert chat.messages[0]["type"] == "pullRequest"
    assert chat.messages[0]["prEvent"] == "prOpened"
    assert chat.messages[0]["prActorLogin"] == "dev1"
    assert chat.messages[0]["taskToStatus"] == "in_progress"


def _deliver(event: str, payload: dict, state: str = "in_progress") -> dict:
    store = InMemoryTaskStore()
    store.seed_team("ws1", "team1", "acme/app")
    store.seed_task("ws1", "team1", "42", {"state": state, "title": "Bug"})
    chat = InMemoryChatStore()
    processor = GitHubWebhookProcessor(
        store=store, chat_store=chat, webhook_secret="secret"
    )
    body = json.dumps(payload).encode()
    processor.handle_delivery(
        event=event,
        payload=payload,
        raw_body=body,
        signature_header=_sign(body, "secret"),
    )
    return chat.messages[0]


def test_merged_pr_chat_names_the_merger():
    payload = load_fixture("pr_opened.json")
    payload["action"] = "closed"
    payload["pull_request"].update(
        state="closed", merged=True, merged_by={"login": "lead1"}
    )
    message = _deliver("pull_request", payload)
    assert message["prActorLogin"] == "lead1"
    assert message["taskToStatus"] == "completed"


def test_closed_pr_chat_names_the_sender():
    payload = load_fixture("pr_opened.json")
    payload["action"] = "closed"
    payload["sender"] = {"login": "lead1"}
    message = _deliver("pull_request", payload)
    assert message["prActorLogin"] == "lead1"
    assert message["taskToStatus"] == "in_progress"


def test_approved_pr_chat_names_the_reviewer():
    payload = load_fixture("pr_opened.json")
    payload["action"] = "submitted"
    payload["review"] = {"state": "approved", "user": {"login": "rev1"}}
    message = _deliver("pull_request_review", payload, state="started")
    assert message["prActorLogin"] == "rev1"
    assert message["taskToStatus"] == "started"


def test_processor_ignores_pr_when_task_is_completed():
    store = InMemoryTaskStore()
    store.seed_team("ws1", "team1", "acme/app")
    store.seed_task(
        "ws1",
        "team1",
        "42",
        {
            "state": "completed",
            "title": "Bug",
            "linked_pr": {"number": 7, "merged": True, "state": "closed"},
        },
    )
    chat = InMemoryChatStore()
    processor = GitHubWebhookProcessor(
        store=store,
        chat_store=chat,
        webhook_secret="secret",
    )
    payload = load_fixture("pr_opened.json")
    body = json.dumps(payload).encode()
    result = processor.handle_delivery(
        event="pull_request",
        payload=payload,
        raw_body=body,
        signature_header=_sign(body, "secret"),
    )

    assert result["ok"] is True
    assert result["updated"] == 0
    task = store.get_task("ws1", "team1", "42")
    assert task["state"] == "completed"
    assert task["linked_pr"]["number"] == 7
    assert store.activities("ws1", "team1", "42") == []
    assert chat.messages == []


def test_processor_rejects_bad_signature():
    store = InMemoryTaskStore()
    processor = GitHubWebhookProcessor(store=store, webhook_secret="secret")
    payload = load_fixture("pr_opened.json")
    body = json.dumps(payload).encode()
    result = processor.handle_delivery(
        event="pull_request",
        payload=payload,
        raw_body=body,
        signature_header="sha256=invalid",
    )
    assert result["ok"] is False
    assert result["status"] == 401


def test_processor_handles_issue_reopened():
    store = InMemoryTaskStore()
    store.seed_team("ws1", "team1", "acme/app")
    store.seed_task("ws1", "team1", "42", {"state": "closed"})

    processor = GitHubWebhookProcessor(store=store, webhook_secret="sec")
    payload = load_fixture("issue_reopened.json")
    body = json.dumps(payload).encode()
    result = processor.handle_delivery(
        event="issues",
        payload=payload,
        raw_body=body,
        signature_header=_sign(body, "sec"),
    )
    assert result["updated"] == 1
    assert store.get_task("ws1", "team1", "42")["state"] == "open"