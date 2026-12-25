"""Razorpay subscription callable + webhook. Plan state is server-written only."""

from __future__ import annotations

import hashlib
import hmac
import json
import os
from typing import Any

import requests
from firebase_admin import firestore
from firebase_functions import https_fn, options

HttpsError = https_fn.HttpsError


def _db():
    return firestore.client()


def _subscription_write(uid: str, *, plan: str, status: str, subscription_id: str | None = None) -> None:
    payload: dict[str, Any] = {
        "subscription": {
            "plan": plan,
            "status": status,
        }
    }
    if subscription_id:
        payload["subscription"]["razorpaySubscriptionId"] = subscription_id
    _db().collection("Users").document(uid).set(payload, merge=True)


def create_razorpay_subscription_handler(req: https_fn.CallableRequest) -> dict[str, Any]:
    if not req.auth or not req.auth.uid:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.UNAUTHENTICATED,
            "Sign in required",
        )

    key_id = (os.environ.get("RAZORPAY_KEY_ID") or "").strip()
    key_secret = (os.environ.get("RAZORPAY_KEY_SECRET") or "").strip()
    plan_id = (os.environ.get("RAZORPAY_PLAN_ID") or "").strip()
    if not key_id or not key_secret:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            "Payments not configured yet",
        )

    uid = req.auth.uid
    total_count = int(os.environ.get("RAZORPAY_TOTAL_COUNT", "120"))
    body = {
        "plan_id": plan_id or "plan_devhub_pro",
        "total_count": total_count,
        "customer_notify": 1,
        "notes": {"firebaseUid": uid},
    }
    response = requests.post(
        "https://api.razorpay.com/v1/subscriptions",
        json=body,
        auth=(key_id, key_secret),
        timeout=30,
    )
    if response.status_code >= 400:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.INTERNAL,
            "Could not create subscription",
        )
    data = response.json()
    subscription_id = str(data.get("id", "")).strip()
    _subscription_write(
        uid,
        plan="free",
        status="pending",
        subscription_id=subscription_id or None,
    )
    return {
        "configured": True,
        "subscriptionId": subscription_id,
        "keyId": key_id,
    }


@https_fn.on_call(
    secrets=["RAZORPAY_KEY_ID", "RAZORPAY_KEY_SECRET", "RAZORPAY_PLAN_ID"],
)
def create_razorpay_subscription(req: https_fn.CallableRequest) -> dict[str, Any]:
    return create_razorpay_subscription_handler(req)


def razorpay_webhook_handler(req: https_fn.Request) -> https_fn.Response:
    secret = (os.environ.get("RAZORPAY_WEBHOOK_SECRET") or "").strip()
    if not secret:
        return https_fn.Response("Payments not configured", status=501)

    body = req.get_data()
    signature = req.headers.get("X-Razorpay-Signature", "")
    expected = hmac.new(secret.encode(), body, hashlib.sha256).hexdigest()
    if not hmac.compare_digest(expected, signature):
        return https_fn.Response("Invalid signature", status=401)

    try:
        event = json.loads(body.decode())
    except json.JSONDecodeError:
        return https_fn.Response("Bad payload", status=400)

    event_name = str(event.get("event", ""))
    entity = (
        event.get("payload", {})
        .get("subscription", {})
        .get("entity", {})
    )
    uid = str((entity.get("notes") or {}).get("firebaseUid", "")).strip()
    sub_id = str(entity.get("id", "")).strip()
    if not uid:
        return https_fn.Response("ok", status=200)

    if event_name in {"subscription.activated", "subscription.charged"}:
        _subscription_write(uid, plan="pro", status="active", subscription_id=sub_id or None)
    elif event_name in {"subscription.cancelled", "subscription.halted"}:
        _subscription_write(uid, plan="free", status="cancelled", subscription_id=sub_id or None)
    elif event_name == "subscription.completed":
        _subscription_write(uid, plan="free", status="expired", subscription_id=sub_id or None)
    elif event_name == "subscription.pending":
        _subscription_write(uid, plan="free", status="pending", subscription_id=sub_id or None)

    return https_fn.Response("ok", status=200)


@https_fn.on_request(
    secrets=["RAZORPAY_WEBHOOK_SECRET"],
    cors=options.CorsOptions(cors_origins="*", cors_methods=["post"]),
)
def razorpay_webhook(req: https_fn.Request) -> https_fn.Response:
    return razorpay_webhook_handler(req)