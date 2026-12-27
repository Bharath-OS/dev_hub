"""Tests for verify_razorpay_subscription callable (mocked HTTP)."""

from __future__ import annotations

import hashlib
import hmac
from unittest import mock

import pytest

from subscriptions import razorpay_subscription as mod


def _auth_req(uid: str = "uid-1", data: dict | None = None):
    req = mock.MagicMock()
    req.auth = mock.MagicMock(uid=uid)
    req.data = data if data is not None else {}
    return req


def _sig(payment_id: str, subscription_id: str, secret: str) -> str:
    payload = f"{payment_id}|{subscription_id}".encode()
    return hmac.new(secret.encode(), payload, hashlib.sha256).hexdigest()


def _mock_user_doc(
    monkeypatch,
    *,
    subscription: dict | None,
):
    mock_db = mock.MagicMock()
    user_ref = mock.MagicMock()
    snap = mock.MagicMock()
    if subscription is None:
        snap.exists = False
        snap.to_dict.return_value = {}
    else:
        snap.exists = True
        snap.to_dict.return_value = {"subscription": subscription}
    user_ref.get.return_value = snap
    mock_db.collection.return_value.document.return_value = user_ref
    monkeypatch.setattr(mod, "_db", lambda: mock_db)
    return user_ref


def _fake_get_subscription(entity: dict, *, status_code: int = 200):
    def fake_get(url, auth=None, timeout=None):
        response = mock.MagicMock()
        response.status_code = status_code
        response.json.return_value = entity
        return response

    return fake_get


def test_verify_requires_auth(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    req = mock.MagicMock()
    req.auth = None
    req.data = {}
    with pytest.raises(mod.HttpsError) as exc:
        mod.verify_razorpay_subscription_handler(req)
    assert "unauthenticated" in str(exc.value.code).lower()


def test_verify_valid_signature_and_active(monkeypatch):
    secret = "whsec_secret"
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", secret)
    user_ref = _mock_user_doc(
        monkeypatch,
        subscription={
            "razorpaySubscriptionId": "sub_stored",
            "plan": "free",
            "status": "pending",
        },
    )
    monkeypatch.setattr(
        mod.requests,
        "get",
        _fake_get_subscription(
            {
                "id": "sub_stored",
                "status": "active",
                "plan_id": "plan_yearly",
                "notes": {"firebaseUid": "uid-1"},
            }
        ),
    )
    monkeypatch.setattr(mod, "_plan_period_for_id", lambda plan_id: "yearly")

    payment_id = "pay_abc"
    signature = _sig(payment_id, "sub_stored", secret)
    out = mod.verify_razorpay_subscription_handler(
        _auth_req(
            data={
                "razorpay_payment_id": payment_id,
                "razorpay_subscription_id": "sub_stored",
                "razorpay_signature": signature,
            }
        )
    )
    assert out == {"plan": "pro", "status": "active"}
    written = user_ref.set.call_args[0][0]
    assert written["subscription"]["plan"] == "pro"
    assert written["subscription"]["status"] == "active"
    assert written["subscription"]["razorpaySubscriptionId"] == "sub_stored"
    assert written["subscription"]["razorpayPlanId"] == "plan_yearly"
    assert written["subscription"]["period"] == "yearly"


def test_verify_invalid_signature(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    _mock_user_doc(
        monkeypatch,
        subscription={"razorpaySubscriptionId": "sub_stored"},
    )
    with pytest.raises(mod.HttpsError) as exc:
        mod.verify_razorpay_subscription_handler(
            _auth_req(
                data={
                    "razorpay_payment_id": "pay_abc",
                    "razorpay_subscription_id": "sub_stored",
                    "razorpay_signature": "deadbeef",
                }
            )
        )
    assert "invalid-argument" in str(exc.value.code).lower()
    assert "secret" not in str(exc.value).lower()


def test_verify_uid_mismatch(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    _mock_user_doc(
        monkeypatch,
        subscription={"razorpaySubscriptionId": "sub_stored"},
    )
    monkeypatch.setattr(
        mod.requests,
        "get",
        _fake_get_subscription(
            {
                "id": "sub_stored",
                "status": "active",
                "plan_id": "plan_m",
                "notes": {"firebaseUid": "other-uid"},
            }
        ),
    )
    with pytest.raises(mod.HttpsError) as exc:
        mod.verify_razorpay_subscription_handler(_auth_req(data={}))
    assert "permission-denied" in str(exc.value.code).lower()


def test_verify_authenticated_status_sets_pro(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    user_ref = _mock_user_doc(
        monkeypatch,
        subscription={"razorpaySubscriptionId": "sub_auth"},
    )
    monkeypatch.setattr(
        mod.requests,
        "get",
        _fake_get_subscription(
            {
                "id": "sub_auth",
                "status": "authenticated",
                "plan_id": "plan_m",
                "notes": {"firebaseUid": "uid-1"},
            }
        ),
    )
    monkeypatch.setattr(mod, "_plan_period_for_id", lambda plan_id: "monthly")
    out = mod.verify_razorpay_subscription_handler(_auth_req(data={}))
    assert out == {"plan": "pro", "status": "active"}
    written = user_ref.set.call_args[0][0]
    assert written["subscription"]["plan"] == "pro"
    assert written["subscription"]["status"] == "active"


def test_verify_created_leaves_pending(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    user_ref = _mock_user_doc(
        monkeypatch,
        subscription={
            "razorpaySubscriptionId": "sub_created",
            "plan": "free",
            "status": "pending",
        },
    )
    monkeypatch.setattr(
        mod.requests,
        "get",
        _fake_get_subscription(
            {
                "id": "sub_created",
                "status": "created",
                "plan_id": "plan_m",
                "notes": {"firebaseUid": "uid-1"},
            }
        ),
    )
    out = mod.verify_razorpay_subscription_handler(_auth_req(data={}))
    assert out == {"plan": "free", "status": "pending"}
    user_ref.set.assert_not_called()


def test_verify_cancelled_maps_like_webhook(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    user_ref = _mock_user_doc(
        monkeypatch,
        subscription={"razorpaySubscriptionId": "sub_c"},
    )
    monkeypatch.setattr(
        mod.requests,
        "get",
        _fake_get_subscription(
            {
                "id": "sub_c",
                "status": "cancelled",
                "plan_id": "plan_m",
                "notes": {"firebaseUid": "uid-1"},
            }
        ),
    )
    monkeypatch.setattr(mod, "_plan_period_for_id", lambda plan_id: "monthly")
    out = mod.verify_razorpay_subscription_handler(_auth_req(data={}))
    assert out == {"plan": "free", "status": "cancelled"}
    written = user_ref.set.call_args[0][0]
    assert written["subscription"]["status"] == "cancelled"


def test_verify_halted_maps_like_webhook(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    user_ref = _mock_user_doc(
        monkeypatch,
        subscription={"razorpaySubscriptionId": "sub_h"},
    )
    monkeypatch.setattr(
        mod.requests,
        "get",
        _fake_get_subscription(
            {
                "id": "sub_h",
                "status": "halted",
                "plan_id": "plan_m",
                "notes": {"firebaseUid": "uid-1"},
            }
        ),
    )
    monkeypatch.setattr(mod, "_plan_period_for_id", lambda plan_id: "monthly")
    out = mod.verify_razorpay_subscription_handler(_auth_req(data={}))
    assert out == {"plan": "free", "status": "cancelled"}


def test_verify_completed_maps_like_webhook(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    user_ref = _mock_user_doc(
        monkeypatch,
        subscription={"razorpaySubscriptionId": "sub_done"},
    )
    monkeypatch.setattr(
        mod.requests,
        "get",
        _fake_get_subscription(
            {
                "id": "sub_done",
                "status": "completed",
                "plan_id": "plan_m",
                "notes": {"firebaseUid": "uid-1"},
            }
        ),
    )
    monkeypatch.setattr(mod, "_plan_period_for_id", lambda plan_id: "monthly")
    out = mod.verify_razorpay_subscription_handler(_auth_req(data={}))
    assert out == {"plan": "free", "status": "expired"}


def test_verify_missing_stored_id(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    _mock_user_doc(monkeypatch, subscription={"plan": "free", "status": "pending"})
    with pytest.raises(mod.HttpsError) as exc:
        mod.verify_razorpay_subscription_handler(_auth_req(data={}))
    assert "failed-precondition" in str(exc.value.code).lower()


def test_verify_razorpay_api_error(monkeypatch):
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "secret")
    _mock_user_doc(
        monkeypatch,
        subscription={"razorpaySubscriptionId": "sub_x"},
    )
    monkeypatch.setattr(
        mod.requests,
        "get",
        _fake_get_subscription({"error": {"description": "boom"}}, status_code=500),
    )
    with pytest.raises(mod.HttpsError) as exc:
        mod.verify_razorpay_subscription_handler(_auth_req(data={}))
    assert "internal" in str(exc.value.code).lower()
    # No secrets leaked in error message
    assert "secret" not in str(exc.value).lower()
    assert "rzp_test" not in str(exc.value)


def test_verify_uses_passed_subscription_id_when_no_stored(monkeypatch):
    secret = "secret"
    monkeypatch.setenv("RAZORPAY_KEY_ID", "rzp_test")
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", secret)
    user_ref = _mock_user_doc(monkeypatch, subscription=None)
    monkeypatch.setattr(
        mod.requests,
        "get",
        _fake_get_subscription(
            {
                "id": "sub_passed",
                "status": "active",
                "plan_id": "plan_m",
                "notes": {"firebaseUid": "uid-1"},
            }
        ),
    )
    monkeypatch.setattr(mod, "_plan_period_for_id", lambda plan_id: "monthly")
    payment_id = "pay_1"
    signature = _sig(payment_id, "sub_passed", secret)
    out = mod.verify_razorpay_subscription_handler(
        _auth_req(
            data={
                "razorpay_payment_id": payment_id,
                "razorpay_subscription_id": "sub_passed",
                "razorpay_signature": signature,
            }
        )
    )
    assert out == {"plan": "pro", "status": "active"}
    user_ref.set.assert_called_once()
