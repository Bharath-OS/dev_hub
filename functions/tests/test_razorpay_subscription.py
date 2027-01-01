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
    req.data = {}
    with pytest.raises(mod.HttpsError) as exc:
        mod.create_razorpay_subscription_handler(req)
    assert "failed-precondition" in str(exc.value.code).lower()


def test_create_subscription_rejects_unknown_plan(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    monkeypatch.setenv("RAZORPAY_PLAN_ID", "plan_allowed")
    monkeypatch.setattr(
        mod,
        "_load_devhub_plans",
        lambda: [{"id": "plan_allowed", "period": "monthly", "item": {"name": "DevHub Pro"}}],
    )
    req = mock.MagicMock()
    req.auth = mock.MagicMock(uid="uid-1")
    req.data = {"planId": "plan_evil"}
    with pytest.raises(mod.HttpsError) as exc:
        mod.create_razorpay_subscription_handler(req)
    assert "invalid-argument" in str(exc.value.code).lower()


def test_create_subscription_uses_yearly_total_count(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    monkeypatch.setenv("RAZORPAY_PLAN_ID", "plan_monthly")
    plans = [
        {"id": "plan_monthly", "period": "monthly", "item": {"name": "DevHub Pro Plan"}},
        {"id": "plan_yearly", "period": "yearly", "item": {"name": "DevHub Yearly Pro Plan"}},
    ]
    monkeypatch.setattr(mod, "_load_devhub_plans", lambda: plans)

    captured: dict = {}

    def fake_post(url, json=None, auth=None, timeout=None):
        captured["body"] = json
        response = mock.MagicMock()
        response.status_code = 200
        response.json.return_value = {"id": "sub_new"}
        return response

    monkeypatch.setattr(mod.requests, "post", fake_post)
    mock_db = mock.MagicMock()
    monkeypatch.setattr(mod, "_db", lambda: mock_db)

    req = mock.MagicMock()
    req.auth = mock.MagicMock(uid="uid-1")
    req.data = {"planId": "plan_yearly"}
    out = mod.create_razorpay_subscription_handler(req)
    assert out["subscriptionId"] == "sub_new"
    assert captured["body"]["plan_id"] == "plan_yearly"
    assert captured["body"]["total_count"] == 10


def test_list_plans_returns_only_devhub_and_allowlisted(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    monkeypatch.setenv("RAZORPAY_PLAN_ID", "plan_default")
    monkeypatch.setenv("RAZORPAY_PLAN_IDS", "plan_extra")

    raw_plans = [
        {
            "id": "plan_default",
            "period": "monthly",
            "interval": 1,
            "item": {
                "name": "DevHub Pro Plan",
                "description": "Monthly",
                "amount": 39900,
                "currency": "INR",
            },
        },
        {
            "id": "plan_other",
            "period": "monthly",
            "interval": 1,
            "item": {"name": "Other SaaS", "amount": 100, "currency": "INR"},
        },
        {
            "id": "plan_extra",
            "period": "yearly",
            "interval": 1,
            "item": {
                "name": "Legacy Plan",
                "description": "Yearly",
                "amount": 399900,
                "currency": "INR",
            },
        },
    ]
    monkeypatch.setattr(mod, "_fetch_all_razorpay_plans", lambda key_id, key_secret: raw_plans)
    mod._invalidate_plan_cache()

    req = mock.MagicMock()
    req.auth = mock.MagicMock(uid="uid-1")
    result = mod.list_subscription_plans_handler(req)
    ids = {p["id"] for p in result["plans"]}
    assert ids == {"plan_default", "plan_extra"}
    by_id = {p["id"]: p for p in result["plans"]}
    assert by_id["plan_default"]["amount"] == 39900


def test_list_plans_uses_short_lived_cache(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    monkeypatch.setenv("RAZORPAY_PLAN_ID", "plan_default")
    calls = {"n": 0}

    def fetch(*_args):
        calls["n"] += 1
        return [
            {
                "id": "plan_default",
                "period": "monthly",
                "interval": 1,
                "item": {
                    "name": "DevHub Pro Plan",
                    "amount": 39900,
                    "currency": "INR",
                },
            }
        ]

    monkeypatch.setattr(mod, "_fetch_all_razorpay_plans", fetch)
    mod._invalidate_plan_cache()
    req = mock.MagicMock()
    req.auth = mock.MagicMock(uid="uid-1")
    mod.list_subscription_plans_handler(req)
    mod.list_subscription_plans_handler(req)
    assert calls["n"] == 1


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
                    "plan_id": "plan_yearly",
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
    monkeypatch.setattr(
        mod,
        "_plan_period_for_id",
        lambda plan_id: "yearly" if plan_id == "plan_yearly" else "monthly",
    )

    resp = mod.razorpay_webhook_handler(req)
    assert resp.status_code == 200
    user_ref.set.assert_called_once()
    written = user_ref.set.call_args[0][0]
    assert written["subscription"]["plan"] == "pro"
    assert written["subscription"]["status"] == "active"
    assert written["subscription"]["razorpayPlanId"] == "plan_yearly"
    assert written["subscription"]["period"] == "yearly"


def _mock_stored_subscription(monkeypatch, subscription: dict):
    mock_db = mock.MagicMock()
    user_ref = mock.MagicMock()
    snap = mock.MagicMock()
    snap.exists = True
    snap.to_dict.return_value = {"subscription": subscription}
    user_ref.get.return_value = snap
    mock_db.collection.return_value.document.return_value = user_ref
    monkeypatch.setattr(mod, "_db", lambda: mock_db)
    return user_ref


def test_create_subscription_refuses_active_pro(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    monkeypatch.setenv("RAZORPAY_PLAN_ID", "plan_monthly")
    monkeypatch.setattr(
        mod,
        "_load_devhub_plans",
        lambda: [{"id": "plan_monthly", "period": "monthly", "item": {"name": "DevHub Pro"}}],
    )
    user_ref = _mock_stored_subscription(
        monkeypatch,
        {"plan": "pro", "status": "active", "razorpaySubscriptionId": "sub_live"},
    )
    posted = {"n": 0}

    def fake_post(*_args, **_kwargs):
        posted["n"] += 1
        raise AssertionError("create must not start a second checkout for Pro")

    monkeypatch.setattr(mod.requests, "post", fake_post)
    req = mock.MagicMock()
    req.auth = mock.MagicMock(uid="uid-1")
    req.data = {"planId": "plan_monthly"}
    with pytest.raises(mod.HttpsError) as exc:
        mod.create_razorpay_subscription_handler(req)
    assert "failed-precondition" in str(exc.value.code).lower()
    assert "already on Pro" in str(exc.value)
    assert posted["n"] == 0
    user_ref.set.assert_not_called()


def test_create_subscription_reuses_pending_subscription(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    monkeypatch.setenv("RAZORPAY_PLAN_ID", "plan_monthly")
    monkeypatch.setattr(
        mod,
        "_load_devhub_plans",
        lambda: [{"id": "plan_monthly", "period": "monthly", "item": {"name": "DevHub Pro"}}],
    )
    user_ref = _mock_stored_subscription(
        monkeypatch,
        {
            "plan": "free",
            "status": "pending",
            "razorpaySubscriptionId": "sub_pending",
            "razorpayPlanId": "plan_monthly",
            "period": "monthly",
        },
    )
    posted = {"n": 0}

    def fake_post(*_args, **_kwargs):
        posted["n"] += 1
        raise AssertionError("pending checkout must reuse the stored subscription")

    monkeypatch.setattr(mod.requests, "post", fake_post)
    req = mock.MagicMock()
    req.auth = mock.MagicMock(uid="uid-1")
    req.data = {"planId": "plan_monthly"}
    out = mod.create_razorpay_subscription_handler(req)
    assert out["subscriptionId"] == "sub_pending"
    assert out["planId"] == "plan_monthly"
    assert posted["n"] == 0
    user_ref.set.assert_not_called()