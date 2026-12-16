"""HTTP adapter for Firebase Functions `https_fn.Request`."""

from __future__ import annotations

import json
from typing import Any

from firebase_admin import firestore

from github_webhook.application.webhook_processor import GitHubWebhookProcessor
from github_webhook.data.firestore_chat_store import FirestoreChatStore
from github_webhook.data.firestore_task_store import FirestoreTaskStore

try:
    from firebase_functions import https_fn
except ImportError:  # pragma: no cover - tests import processor directly
    https_fn = None  # type: ignore[assignment]


def build_processor(db: Any | None = None) -> GitHubWebhookProcessor:
    client = db or firestore.client()
    return GitHubWebhookProcessor(
        store=FirestoreTaskStore(client),
        chat_store=FirestoreChatStore(client),
    )


def handle_github_webhook_request(req: Any) -> Any:
    """Single entry for GitHub webhooks (`github_webhook` Cloud Function)."""
    assert https_fn is not None

    if req.method == "GET":
        return https_fn.Response("DevHub GitHub webhook OK", status=200)

    if req.method != "POST":
        return https_fn.Response("Method not allowed", status=405)

    raw = req.get_data() or b""
    signature = req.headers.get("X-Hub-Signature-256")
    event = req.headers.get("X-GitHub-Event", "")
    payload = req.get_json(silent=True) or {}

    processor = build_processor()
    result = processor.handle_delivery(
        event=event,
        payload=payload,
        raw_body=raw,
        signature_header=signature,
    )

    status = int(result.get("status", 200))
    if status == 401:
        return https_fn.Response("Invalid signature", status=401)
    if status == 500:
        return https_fn.Response(
            f"Webhook error: {result.get('error', 'unknown')}",
            status=500,
        )

    body = {k: v for k, v in result.items() if k not in ("status", "error")}
    return https_fn.Response(
        json.dumps(body),
        status=200,
        content_type="application/json",
    )