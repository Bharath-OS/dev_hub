"""Razorpay subscription callable + webhook. Plan state is server-written only."""

from __future__ import annotations

import hashlib
import hmac
import json
import os
import time
from typing import Any

import requests
from firebase_admin import firestore
from firebase_functions import https_fn, options

HttpsError = https_fn.HttpsError

_PLAN_CACHE_TTL_SECONDS = 60.0
_plan_cache: tuple[float, list[dict[str, Any]]] | None = None


def _invalidate_plan_cache() -> None:
    global _plan_cache
    _plan_cache = None


def _db():
    return firestore.client()


def _razorpay_keys() -> tuple[str, str]:
    key_id = (os.environ.get("RAZORPAY_KEY_ID") or "").strip()
    key_secret = (os.environ.get("RAZORPAY_KEY_SECRET") or "").strip()
    return key_id, key_secret


def _default_plan_id() -> str:
    return (os.environ.get("RAZORPAY_PLAN_ID") or "").strip()


def _extra_plan_ids() -> set[str]:
    raw = (os.environ.get("RAZORPAY_PLAN_IDS") or "").strip()
    if not raw:
        return set()
    return {part.strip() for part in raw.split(",") if part.strip()}


def _is_devhub_plan(plan: dict[str, Any]) -> bool:
    item = plan.get("item") or {}
    name = str(item.get("name") or "")
    return name.startswith("DevHub")


def _serialize_plan(plan: dict[str, Any]) -> dict[str, Any]:
    item = plan.get("item") or {}
    return {
        "id": str(plan.get("id", "")).strip(),
        "name": str(item.get("name") or "").strip(),
        "description": str(item.get("description") or "").strip(),
        "amount": int(item.get("amount") or 0),
        "currency": str(item.get("currency") or "INR"),
        "period": str(plan.get("period") or "").strip(),
        "interval": int(plan.get("interval") or 1),
    }


def _fetch_all_razorpay_plans(key_id: str, key_secret: str) -> list[dict[str, Any]]:
    response = requests.get(
        "https://api.razorpay.com/v1/plans",
        params={"count": 100},
        auth=(key_id, key_secret),
        timeout=30,
    )
    if response.status_code >= 400:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.INTERNAL,
            "Could not load subscription plans",
        )
    data = response.json()
    items = data.get("items")
    if not isinstance(items, list):
        return []
    return [item for item in items if isinstance(item, dict)]


def _load_devhub_plans(*, force_refresh: bool = False) -> list[dict[str, Any]]:
    global _plan_cache
    now = time.monotonic()
    if not force_refresh and _plan_cache is not None:
        cached_at, cached_plans = _plan_cache
        if now - cached_at < _PLAN_CACHE_TTL_SECONDS:
            return cached_plans

    key_id, key_secret = _razorpay_keys()
    if not key_id or not key_secret:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            "Payments not configured yet",
        )

    raw = _fetch_all_razorpay_plans(key_id, key_secret)
    allow_extra = _extra_plan_ids()
    default_id = _default_plan_id()
    selected: dict[str, dict[str, Any]] = {}
    for plan in raw:
        plan_id = str(plan.get("id", "")).strip()
        if not plan_id:
            continue
        if _is_devhub_plan(plan) or plan_id in allow_extra or plan_id == default_id:
            selected[plan_id] = plan

    if default_id and default_id not in selected:
        for plan in raw:
            if str(plan.get("id", "")).strip() == default_id:
                selected[default_id] = plan
                break

    plans = list(selected.values())
    _plan_cache = (now, plans)
    return plans


def _allowlisted_plan_ids() -> set[str]:
    ids = set(_extra_plan_ids())
    default_id = _default_plan_id()
    if default_id:
        ids.add(default_id)
    for plan in _load_devhub_plans():
        plan_id = str(plan.get("id", "")).strip()
        if plan_id:
            ids.add(plan_id)
    return ids


def _plan_by_id(plan_id: str) -> dict[str, Any] | None:
    for plan in _load_devhub_plans():
        if str(plan.get("id", "")).strip() == plan_id:
            return plan
    return None


def _plan_period_for_id(plan_id: str) -> str:
    plan = _plan_by_id(plan_id)
    if not plan:
        return ""
    return str(plan.get("period") or "").strip().lower()


def _total_count_for_plan(plan: dict[str, Any]) -> int:
    period = str(plan.get("period") or "").strip().lower()
    if period == "yearly":
        return int(os.environ.get("RAZORPAY_YEARLY_TOTAL_COUNT", "10"))
    return int(os.environ.get("RAZORPAY_TOTAL_COUNT", "120"))


def _subscription_write(
    uid: str,
    *,
    plan: str,
    status: str,
    subscription_id: str | None = None,
    razorpay_plan_id: str | None = None,
    period: str | None = None,
) -> None:
    subscription: dict[str, Any] = {
        "plan": plan,
        "status": status,
    }
    if subscription_id:
        subscription["razorpaySubscriptionId"] = subscription_id
    if razorpay_plan_id:
        subscription["razorpayPlanId"] = razorpay_plan_id
    if period:
        subscription["period"] = period
    _db().collection("Users").document(uid).set(
        {"subscription": subscription}, merge=True
    )


def list_subscription_plans_handler(req: https_fn.CallableRequest) -> dict[str, Any]:
    if not req.auth or not req.auth.uid:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.UNAUTHENTICATED,
            "Sign in required",
        )
    plans = [_serialize_plan(plan) for plan in _load_devhub_plans()]
    plans.sort(key=lambda p: (p.get("period") != "yearly", p.get("amount", 0)))
    key_id, _ = _razorpay_keys()
    return {"configured": True, "keyId": key_id, "plans": plans}


def create_razorpay_subscription_handler(
    req: https_fn.CallableRequest,
) -> dict[str, Any]:
    if not req.auth or not req.auth.uid:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.UNAUTHENTICATED,
            "Sign in required",
        )

    key_id, key_secret = _razorpay_keys()
    if not key_id or not key_secret:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            "Payments not configured yet",
        )

    data = req.data if isinstance(req.data, dict) else {}
    requested_plan_id = str(data.get("planId") or "").strip()
    default_plan_id = _default_plan_id()
    plan_id = requested_plan_id or default_plan_id
    if not plan_id:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            "Payments not configured yet",
        )

    allowlist = _allowlisted_plan_ids()
    if plan_id not in allowlist:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
            "Unknown subscription plan",
        )

    plan = _plan_by_id(plan_id)
    if plan is None:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
            "Unknown subscription plan",
        )

    uid = req.auth.uid
    total_count = _total_count_for_plan(plan)
    body = {
        "plan_id": plan_id,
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
    response_data = response.json()
    subscription_id = str(response_data.get("id", "")).strip()
    period = str(plan.get("period") or "").strip().lower()
    _subscription_write(
        uid,
        plan="free",
        status="pending",
        subscription_id=subscription_id or None,
        razorpay_plan_id=plan_id,
        period=period or None,
    )
    return {
        "configured": True,
        "subscriptionId": subscription_id,
        "keyId": key_id,
        "planId": plan_id,
        "period": period,
    }


@https_fn.on_call(
    secrets=["RAZORPAY_KEY_ID", "RAZORPAY_KEY_SECRET", "RAZORPAY_PLAN_ID"],
)
def list_subscription_plans(req: https_fn.CallableRequest) -> dict[str, Any]:
    return list_subscription_plans_handler(req)


@https_fn.on_call(
    secrets=["RAZORPAY_KEY_ID", "RAZORPAY_KEY_SECRET", "RAZORPAY_PLAN_ID"],
)
def create_razorpay_subscription(req: https_fn.CallableRequest) -> dict[str, Any]:
    return create_razorpay_subscription_handler(req)


def _stored_subscription(uid: str) -> dict[str, Any]:
    snap = _db().collection("Users").document(uid).get()
    if not snap.exists:
        return {}
    data = snap.to_dict() or {}
    subscription = data.get("subscription")
    return subscription if isinstance(subscription, dict) else {}


def _fetch_razorpay_subscription(
    subscription_id: str, *, key_id: str, key_secret: str
) -> dict[str, Any]:
    response = requests.get(
        f"https://api.razorpay.com/v1/subscriptions/{subscription_id}",
        auth=(key_id, key_secret),
        timeout=30,
    )
    if response.status_code >= 400:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.INTERNAL,
            "Could not verify subscription",
        )
    data = response.json()
    if not isinstance(data, dict):
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.INTERNAL,
            "Could not verify subscription",
        )
    return data


def _verify_checkout_signature(
    *,
    payment_id: str,
    subscription_id: str,
    signature: str,
    key_secret: str,
) -> None:
    expected = hmac.new(
        key_secret.encode(),
        f"{payment_id}|{subscription_id}".encode(),
        hashlib.sha256,
    ).hexdigest()
    if not hmac.compare_digest(expected, signature):
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
            "Invalid payment signature",
        )


def _plan_status_from_razorpay(rz_status: str) -> tuple[str, str] | None:
    """Map Razorpay subscription status → (plan, status). None = leave pending."""
    status = rz_status.strip().lower()
    if status in {"active", "authenticated"}:
        return "pro", "active"
    if status in {"cancelled", "halted"}:
        return "free", "cancelled"
    if status == "completed":
        return "free", "expired"
    return None


def verify_razorpay_subscription_handler(
    req: https_fn.CallableRequest,
) -> dict[str, Any]:
    if not req.auth or not req.auth.uid:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.UNAUTHENTICATED,
            "Sign in required",
        )

    key_id, key_secret = _razorpay_keys()
    if not key_id or not key_secret:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            "Payments not configured yet",
        )

    uid = req.auth.uid
    data = req.data if isinstance(req.data, dict) else {}
    payment_id = str(data.get("razorpay_payment_id") or "").strip()
    client_subscription_id = str(data.get("razorpay_subscription_id") or "").strip()
    signature = str(data.get("razorpay_signature") or "").strip()

    stored = _stored_subscription(uid)
    stored_subscription_id = str(stored.get("razorpaySubscriptionId") or "").strip()

    # Prefer server-stored id for signature (Razorpay Subscriptions docs).
    signature_subscription_id = stored_subscription_id or client_subscription_id
    fetch_subscription_id = client_subscription_id or stored_subscription_id

    if signature:
        if not payment_id or not signature_subscription_id:
            raise https_fn.HttpsError(
                https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
                "Payment details incomplete",
            )
        _verify_checkout_signature(
            payment_id=payment_id,
            subscription_id=signature_subscription_id,
            signature=signature,
            key_secret=key_secret,
        )

    if not fetch_subscription_id:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            "No subscription to verify",
        )

    entity = _fetch_razorpay_subscription(
        fetch_subscription_id, key_id=key_id, key_secret=key_secret
    )
    notes = entity.get("notes") or {}
    note_uid = str(notes.get("firebaseUid") or "").strip()
    if note_uid != uid:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.PERMISSION_DENIED,
            "Subscription does not belong to this account",
        )

    sub_id = str(entity.get("id") or fetch_subscription_id).strip()
    plan_id = str(entity.get("plan_id") or "").strip()
    rz_status = str(entity.get("status") or "").strip()
    mapped = _plan_status_from_razorpay(rz_status)

    if mapped is None:
        current_plan = str(stored.get("plan") or "free").strip() or "free"
        current_status = str(stored.get("status") or "pending").strip() or "pending"
        return {"plan": current_plan, "status": current_status}

    plan, status = mapped
    period = _plan_period_for_id(plan_id) if plan_id else ""
    _subscription_write(
        uid,
        plan=plan,
        status=status,
        subscription_id=sub_id or None,
        razorpay_plan_id=plan_id or None,
        period=period or None,
    )
    return {"plan": plan, "status": status}


@https_fn.on_call(
    secrets=["RAZORPAY_KEY_ID", "RAZORPAY_KEY_SECRET"],
)
def verify_razorpay_subscription(req: https_fn.CallableRequest) -> dict[str, Any]:
    return verify_razorpay_subscription_handler(req)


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
    entity = event.get("payload", {}).get("subscription", {}).get("entity", {})
    uid = str((entity.get("notes") or {}).get("firebaseUid", "")).strip()
    sub_id = str(entity.get("id", "")).strip()
    plan_id = str(entity.get("plan_id", "")).strip()
    period = _plan_period_for_id(plan_id) if plan_id else ""
    if not uid:
        return https_fn.Response("ok", status=200)

    if event_name in {"subscription.activated", "subscription.charged"}:
        _subscription_write(
            uid,
            plan="pro",
            status="active",
            subscription_id=sub_id or None,
            razorpay_plan_id=plan_id or None,
            period=period or None,
        )
    elif event_name in {"subscription.cancelled", "subscription.halted"}:
        _subscription_write(
            uid,
            plan="free",
            status="cancelled",
            subscription_id=sub_id or None,
            razorpay_plan_id=plan_id or None,
            period=period or None,
        )
    elif event_name == "subscription.completed":
        _subscription_write(
            uid,
            plan="free",
            status="expired",
            subscription_id=sub_id or None,
            razorpay_plan_id=plan_id or None,
            period=period or None,
        )
    elif event_name == "subscription.pending":
        _subscription_write(
            uid,
            plan="free",
            status="pending",
            subscription_id=sub_id or None,
            razorpay_plan_id=plan_id or None,
            period=period or None,
        )

    return https_fn.Response("ok", status=200)


@https_fn.on_request(
    secrets=["RAZORPAY_WEBHOOK_SECRET"],
    cors=options.CorsOptions(cors_origins="*", cors_methods=["post"]),
)
def razorpay_webhook(req: https_fn.Request) -> https_fn.Response:
    return razorpay_webhook_handler(req)
