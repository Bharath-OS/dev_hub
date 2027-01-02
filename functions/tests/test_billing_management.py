"""Cancel, refresh, renewal writes, and invoice ownership."""

from __future__ import annotations

from datetime import datetime, timezone
from unittest import mock

import pytest

from subscriptions import razorpay_subscription as mod


def _auth_req(uid: str = "uid-1", data: dict | None = None):
    req = mock.MagicMock()
    req.auth = mock.MagicMock(uid=uid)
    req.data = data if data is not None else {}
    return req


def _mock_user(monkeypatch, subscription: dict):
    mock_db = mock.MagicMock()
    user_ref = mock.MagicMock()
    snap = mock.MagicMock()
    snap.exists = True
    snap.to_dict.return_value = {"subscription": subscription}
    user_ref.get.return_value = snap
    mock_db.collection.return_value.document.return_value = user_ref
    monkeypatch.setattr(mod, "_db", lambda: mock_db)
    return user_ref


def _entity(**overrides):
    entity = {
        "id": "sub_1",
        "status": "active",
        "plan_id": "plan_m",
        "notes": {"firebaseUid": "uid-1"},
        "start_at": int(datetime(2026, 3, 1, 6, 0, tzinfo=timezone.utc).timestamp()),
        "current_start": int(datetime(2026, 4, 1, 6, 0, tzinfo=timezone.utc).timestamp()),
        "charge_at": int(datetime(2026, 5, 1, 6, 0, tzinfo=timezone.utc).timestamp()),
        "current_end": int(datetime(2026, 5, 1, 6, 0, tzinfo=timezone.utc).timestamp()),
    }
    entity.update(overrides)
    return entity


def _keys(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    monkeypatch.setattr(mod, "_plan_period_for_id", lambda plan_id: "monthly")


def test_refresh_writes_renewal_and_start(monkeypatch):
    _keys(monkeypatch)
    user_ref = _mock_user(
        monkeypatch,
        {"plan": "pro", "status": "active", "razorpaySubscriptionId": "sub_1"},
    )
    monkeypatch.setattr(
        mod,
        "_fetch_razorpay_subscription",
        lambda *args, **kwargs: _entity(),
    )
    monkeypatch.setattr(
        mod,
        "_server_now",
        lambda: datetime(2026, 4, 10, 8, 0, tzinfo=timezone.utc),
    )

    out = mod.refresh_razorpay_subscription_handler(_auth_req())
    written = user_ref.set.call_args[0][0]["subscription"]
    assert written["plan"] == "pro"
    assert written["period"] == "monthly"
    assert written["renewsAt"] == datetime(2026, 5, 1, 6, 0, tzinfo=timezone.utc)
    assert written["startedAt"] == datetime(2026, 3, 1, 6, 0, tzinfo=timezone.utc)
    assert out["renewsAt"] == "2026-05-01T06:00:00Z"
    assert out["canCancel"] is True
    assert out["serverNow"] == "2026-04-10T08:00:00Z"


def test_cancel_refused_on_start_day_using_server_clock(monkeypatch):
    _keys(monkeypatch)
    _mock_user(
        monkeypatch,
        {"plan": "pro", "status": "active", "razorpaySubscriptionId": "sub_1"},
    )
    started = datetime(2026, 4, 1, 20, 0, tzinfo=timezone.utc)  # 2 Apr 01:30 IST
    monkeypatch.setattr(
        mod,
        "_fetch_razorpay_subscription",
        lambda *args, **kwargs: _entity(
            start_at=int(started.timestamp()),
            current_start=int(started.timestamp()),
        ),
    )
    # 2 Apr 2026 10:00 IST is still the Kolkata start day.
    monkeypatch.setattr(
        mod,
        "_server_now",
        lambda: datetime(2026, 4, 2, 4, 30, tzinfo=timezone.utc),
    )
    posted = {"n": 0}

    def fake_post(*_args, **_kwargs):
        posted["n"] += 1
        raise AssertionError("cancel must not call Razorpay on the start day")

    monkeypatch.setattr(mod.requests, "post", fake_post)

    # A caller-supplied device time on the next day must not unlock cancel.
    with pytest.raises(mod.HttpsError) as exc:
        mod.cancel_razorpay_subscription_handler(
            _auth_req(data={"deviceNow": "2026-04-03T00:00:00Z"})
        )
    assert "failed-precondition" in str(exc.value.code).lower()
    assert "2026-04-02T18:30:00Z" in str(exc.value)
    assert posted["n"] == 0


def test_cancel_allowed_on_renewal_day_after_start(monkeypatch):
    _keys(monkeypatch)
    user_ref = _mock_user(
        monkeypatch,
        {"plan": "pro", "status": "active", "razorpaySubscriptionId": "sub_1"},
    )
    renewal = datetime(2026, 5, 1, 6, 0, tzinfo=timezone.utc)
    monkeypatch.setattr(
        mod,
        "_fetch_razorpay_subscription",
        lambda *args, **kwargs: _entity(
            current_start=int(renewal.timestamp()),
            charge_at=int(datetime(2026, 6, 1, 6, 0, tzinfo=timezone.utc).timestamp()),
            current_end=int(datetime(2026, 6, 1, 6, 0, tzinfo=timezone.utc).timestamp()),
        ),
    )
    # Renewal calendar day in Kolkata, well after the March start day.
    monkeypatch.setattr(
        mod,
        "_server_now",
        lambda: datetime(2026, 5, 1, 8, 0, tzinfo=timezone.utc),
    )

    def fake_post(url, json=None, auth=None, timeout=None):
        assert url.endswith("/subscriptions/sub_1/cancel")
        assert json == {"cancel_at_cycle_end": True}
        response = mock.MagicMock()
        response.status_code = 200
        response.json.return_value = {
            "id": "sub_1",
            "status": "active",
            "current_end": int(datetime(2026, 6, 1, 6, 0, tzinfo=timezone.utc).timestamp()),
        }
        return response

    monkeypatch.setattr(mod.requests, "post", fake_post)
    out = mod.cancel_razorpay_subscription_handler(_auth_req())
    written = user_ref.set.call_args[0][0]["subscription"]
    assert out["plan"] == "pro"
    assert out["cancelAtPeriodEnd"] is True
    assert written["plan"] == "pro"
    assert written["status"] == "active"
    assert written["cancelAtPeriodEnd"] is True
    assert written["accessUntil"] == datetime(2026, 6, 1, 6, 0, tzinfo=timezone.utc)


def test_repeat_cancel_is_refused(monkeypatch):
    _keys(monkeypatch)
    _mock_user(
        monkeypatch,
        {
            "plan": "pro",
            "status": "active",
            "razorpaySubscriptionId": "sub_1",
            "cancelAtPeriodEnd": True,
        },
    )
    monkeypatch.setattr(
        mod,
        "_fetch_razorpay_subscription",
        lambda *args, **kwargs: _entity(),
    )
    with pytest.raises(mod.HttpsError) as exc:
        mod.cancel_razorpay_subscription_handler(_auth_req())
    assert "already scheduled" in str(exc.value).lower()


def test_webhook_cancelled_keeps_pro_until_period_end(monkeypatch):
    secret = "whsec_test"
    monkeypatch.setenv("RAZORPAY_WEBHOOK_SECRET", secret)
    monkeypatch.setattr(mod, "_plan_period_for_id", lambda plan_id: "monthly")
    monkeypatch.setattr(
        mod,
        "_server_now",
        lambda: datetime(2026, 4, 10, 8, 0, tzinfo=timezone.utc),
    )
    user_ref = _mock_user(
        monkeypatch,
        {"plan": "pro", "status": "active", "razorpaySubscriptionId": "sub_1"},
    )
    import hashlib
    import hmac
    import json

    payload = {
        "event": "subscription.cancelled",
        "payload": {
            "subscription": {
                "entity": _entity(status="cancelled"),
            }
        },
    }
    body = json.dumps(payload).encode()
    signature = hmac.new(secret.encode(), body, hashlib.sha256).hexdigest()
    req = mock.MagicMock()
    req.get_data.return_value = body
    req.headers = {"X-Razorpay-Signature": signature}
    resp = mod.razorpay_webhook_handler(req)
    assert resp.status_code == 200
    written = user_ref.set.call_args[0][0]["subscription"]
    assert written["plan"] == "pro"
    assert written["cancelAtPeriodEnd"] is True
    assert written["accessUntil"] == datetime(2026, 5, 1, 6, 0, tzinfo=timezone.utc)


def test_verify_scheduled_cancel_does_not_downgrade(monkeypatch):
    _keys(monkeypatch)
    user_ref = _mock_user(
        monkeypatch,
        {
            "plan": "pro",
            "status": "active",
            "razorpaySubscriptionId": "sub_1",
            "cancelAtPeriodEnd": True,
        },
    )
    monkeypatch.setattr(
        mod,
        "_fetch_razorpay_subscription",
        lambda *args, **kwargs: _entity(status="active"),
    )
    monkeypatch.setattr(
        mod,
        "_server_now",
        lambda: datetime(2026, 4, 10, 8, 0, tzinfo=timezone.utc),
    )
    out = mod.verify_razorpay_subscription_handler(_auth_req(data={}))
    assert out == {"plan": "pro", "status": "active"}
    written = user_ref.set.call_args[0][0]["subscription"]
    assert written["plan"] == "pro"
    assert written["cancelAtPeriodEnd"] is True


def test_invoices_reject_foreign_subscription(monkeypatch):
    _keys(monkeypatch)
    _mock_user(
        monkeypatch,
        {"plan": "pro", "status": "active", "razorpaySubscriptionId": "sub_1"},
    )
    monkeypatch.setattr(
        mod,
        "_fetch_razorpay_subscription",
        lambda *args, **kwargs: _entity(notes={"firebaseUid": "someone-else"}),
    )
    listed = {"n": 0}

    def fake_get(*_args, **_kwargs):
        listed["n"] += 1
        raise AssertionError("invoices must not be listed for another account")

    monkeypatch.setattr(mod.requests, "get", fake_get)
    with pytest.raises(mod.HttpsError) as exc:
        mod.list_razorpay_invoices_handler(_auth_req())
    assert "permission-denied" in str(exc.value.code).lower()
    assert listed["n"] == 0


def test_invoices_use_stored_subscription_only(monkeypatch):
    _keys(monkeypatch)
    _mock_user(
        monkeypatch,
        {"plan": "pro", "status": "active", "razorpaySubscriptionId": "sub_1"},
    )
    monkeypatch.setattr(
        mod,
        "_fetch_razorpay_subscription",
        lambda *args, **kwargs: _entity(),
    )

    def fake_get(url, params=None, auth=None, timeout=None):
        assert params["subscription_id"] == "sub_1"
        response = mock.MagicMock()
        response.status_code = 200
        response.json.return_value = {
            "items": [
                {
                    "id": "inv_1",
                    "subscription_id": "sub_1",
                    "status": "paid",
                    "amount": 39900,
                    "currency": "INR",
                    "paid_at": int(datetime(2026, 4, 1, 6, 0, tzinfo=timezone.utc).timestamp()),
                    "short_url": "https://rzp.io/i/inv_1",
                },
                {
                    "id": "inv_other",
                    "subscription_id": "sub_other",
                    "status": "paid",
                    "amount": 100,
                    "currency": "INR",
                },
            ]
        }
        return response

    monkeypatch.setattr(mod.requests, "get", fake_get)
    out = mod.list_razorpay_invoices_handler(
        _auth_req(data={"subscription_id": "sub_other"})
    )
    assert [row["id"] for row in out["invoices"]] == ["inv_1"]
    assert out["invoices"][0]["paidAt"] == "2026-04-01T06:00:00Z"
    assert out["invoices"][0]["shortUrl"] == "https://rzp.io/i/inv_1"


def test_refresh_syncs_stored_id_when_plan_is_pending(monkeypatch):
    _keys(monkeypatch)
    user_ref = _mock_user(
        monkeypatch,
        {
            "plan": "free",
            "status": "pending",
            "razorpaySubscriptionId": "sub_1",
        },
    )
    monkeypatch.setattr(
        mod,
        "_fetch_razorpay_subscription",
        lambda *args, **kwargs: _entity(),
    )
    monkeypatch.setattr(
        mod,
        "_server_now",
        lambda: datetime(2026, 4, 10, 8, 0, tzinfo=timezone.utc),
    )

    out = mod.refresh_razorpay_subscription_handler(_auth_req())
    written = user_ref.set.call_args[0][0]["subscription"]
    assert written["plan"] == "pro"
    assert written["status"] == "active"
    assert out["plan"] == "pro"
    assert out["razorpaySubscriptionId"] == "sub_1"


def test_start_day_lock_follows_server_time_not_device(monkeypatch):
    started = datetime(2026, 4, 1, 4, 0, tzinfo=timezone.utc)  # 1 Apr 09:30 IST
    blocked, available = mod._start_day_blocks_cancel(
        started, datetime(2026, 4, 1, 12, 0, tzinfo=timezone.utc)
    )
    assert blocked is True
    assert available == datetime(2026, 4, 1, 18, 30, tzinfo=timezone.utc)
    blocked_next, _ = mod._start_day_blocks_cancel(
        started, datetime(2026, 4, 1, 18, 30, tzinfo=timezone.utc)
    )
    assert blocked_next is False
