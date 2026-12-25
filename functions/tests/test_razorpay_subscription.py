"""Razorpay subscription callable + webhook (no live keys)."""

from __future__ import annotations

import hashlib
import hmac
import json
from unittest import mock

import pytest

from subscriptions import razorpay_subscription as mod


def test_create_subscription_not_configured(monkeypatch):
    monkeypatch.delenv("RAZORPAY_KEY_ID", raising=False)
    monkeypatch.delenv("RAZORPAY_KEY_SECRET", raising=False)
    req = mock.MagicMock()
    req.auth = mock.MagicMock(uid="uid-1")
    with pytest.raises(mod.HttpsError) as exc:
        mod.create_razorpay_subscription_handler(req)
    assert "failed-precondition" in str(exc.value.code).lower()


def test_webhook_rejects_bad_signature(monkeypatch):
    monkeypatch.setenv("RAZORPAY_WEBHOOK_SECRET", "whsec_test")
    body = json.dumps({"event": "subscription.activated"}).encode()
    req = mock.MagicMock()
    req.get_data.return_value = body
    req.headers = {"X-Razorpay-Signature": "bad"}
    resp = mod.razorpay_webhook_handler(req)
    assert resp.status_code == 401


def test_webhook_accepts_valid_signature_and_updates_user(monkeypatch):
    secret = "whsec_test"
    monkeypatch.setenv("RAZORPAY_WEBHOOK_SECRET", secret)
    payload = {
        "event": "subscription.activated",
        "payload": {
            "subscription": {
                "entity": {
                    "id": "sub_123",
                    "status": "active",
                    "notes": {"firebaseUid": "uid-abc"},
                }
            }
        },
    }
    body = json.dumps(payload).encode()
    signature = hmac.new(secret.encode(), body, hashlib.sha256).hexdigest()
    req = mock.MagicMock()
    req.get_data.return_value = body
    req.headers = {"X-Razorpay-Signature": signature}

    mock_db = mock.MagicMock()
    user_ref = mock.MagicMock()
    mock_db.collection.return_value.document.return_value = user_ref
    monkeypatch.setattr(mod, "_db", lambda: mock_db)

    resp = mod.razorpay_webhook_handler(req)
    assert resp.status_code == 200
    user_ref.set.assert_called_once()
    written = user_ref.set.call_args[0][0]
    assert written["subscription"]["plan"] == "pro"
    assert written["subscription"]["status"] == "active"