"""Razorpay subscription callable + webhook. Plan state is server-written only."""

from __future__ import annotations

import hashlib
import hmac
import json
import os
import time
from datetime import datetime, timedelta, timezone
from typing import Any
from zoneinfo import ZoneInfo

import requests
from firebase_admin import firestore
from firebase_functions import https_fn, options

HttpsError = https_fn.HttpsError

_PLAN_CACHE_TTL_SECONDS = 60.0
_plan_cache: tuple[float, list[dict[str, Any]]] | None = None
_BILLING_TZ = ZoneInfo("Asia/Kolkata")
_UNSET = object()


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


def _server_now() -> datetime:
    """Cloud Function clock. Callers cannot supply this time."""
    return datetime.now(timezone.utc)


def _unix_to_datetime(value: Any) -> datetime | None:
    if value is None or value == "":
        return None
    try:
        stamp = int(value)
    except (TypeError, ValueError):
        return None
    if stamp <= 0:
        return None
    return datetime.fromtimestamp(stamp, tz=timezone.utc)


def _as_datetime(value: Any) -> datetime | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        if value.tzinfo is None:
            return value.replace(tzinfo=timezone.utc)
        return value.astimezone(timezone.utc)
    if isinstance(value, str):
        raw = value.strip()
        if not raw:
            return None
        if raw.endswith("Z"):
            raw = raw[:-1] + "+00:00"
        try:
            parsed = datetime.fromisoformat(raw)
        except ValueError:
            return _unix_to_datetime(raw)
        if parsed.tzinfo is None:
            return parsed.replace(tzinfo=timezone.utc)
        return parsed.astimezone(timezone.utc)
    return _unix_to_datetime(value)


def _iso(value: datetime | None) -> str | None:
    if value is None:
        return None
    return value.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")


def _renews_at_from_entity(entity: dict[str, Any]) -> datetime | None:
    return _unix_to_datetime(entity.get("charge_at")) or _unix_to_datetime(
        entity.get("current_end")
    )


def _started_at_from_entity(entity: dict[str, Any]) -> datetime | None:
    return _unix_to_datetime(entity.get("start_at")) or _unix_to_datetime(
        entity.get("current_start")
    )


def _access_until_from_entity(entity: dict[str, Any]) -> datetime | None:
    return _unix_to_datetime(entity.get("current_end")) or _renews_at_from_entity(
        entity
    )


def _period_still_open(access_until: datetime | None, now: datetime) -> bool:
    return access_until is not None and access_until > now


def _kolkata_date(value: datetime):
    return value.astimezone(_BILLING_TZ).date()


def _cancel_available_at(started_at: datetime) -> datetime:
    start_day = _kolkata_date(started_at)
    next_midnight = datetime.combine(
        start_day + timedelta(days=1),
        datetime.min.time(),
        tzinfo=_BILLING_TZ,
    )
    return next_midnight.astimezone(timezone.utc)


def _start_day_blocks_cancel(
    started_at: datetime | None, now: datetime
) -> tuple[bool, datetime | None]:
    """Block cancel on the Asia/Kolkata calendar day of the subscription start."""
    if started_at is None:
        return False, None
    if _kolkata_date(now) <= _kolkata_date(started_at):
        return True, _cancel_available_at(started_at)
    return False, None


def _billing_fields_from_entity(
    entity: dict[str, Any], *, period: str | None = None
) -> dict[str, Any]:
    fields: dict[str, Any] = {}
    renews_at = _renews_at_from_entity(entity)
    started_at = _started_at_from_entity(entity)
    if renews_at is not None:
        fields["renewsAt"] = renews_at
    if started_at is not None:
        fields["startedAt"] = started_at
    if period:
        fields["period"] = period
    return fields


def _subscription_write(
    uid: str,
    *,
    plan: str,
    status: str,
    subscription_id: str | None = None,
    razorpay_plan_id: str | None = None,
    period: str | None = None,
    renews_at: Any = _UNSET,
    started_at: Any = _UNSET,
    cancelled_at: Any = _UNSET,
    access_until: Any = _UNSET,
    cancel_at_period_end: Any = _UNSET,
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
    if renews_at is not _UNSET:
        subscription["renewsAt"] = renews_at
    if started_at is not _UNSET:
        subscription["startedAt"] = started_at
    if cancelled_at is not _UNSET:
        subscription["cancelledAt"] = cancelled_at
    if access_until is not _UNSET:
        subscription["accessUntil"] = access_until
    if cancel_at_period_end is not _UNSET:
        subscription["cancelAtPeriodEnd"] = bool(cancel_at_period_end)
    _db().collection("Users").document(uid).set(
        {"subscription": subscription}, merge=True
    )


def _write_from_entity(
    uid: str,
    entity: dict[str, Any],
    *,
    plan: str,
    status: str,
    period: str | None,
    cancel_at_period_end: bool | None = None,
    cancelled_at: Any = _UNSET,
    access_until: Any = _UNSET,
    clear_schedule: bool = False,
) -> None:
    fields = _billing_fields_from_entity(entity, period=period)
    sub_id = str(entity.get("id") or "").strip() or None
    plan_id = str(entity.get("plan_id") or "").strip() or None
    kwargs: dict[str, Any] = {
        "plan": plan,
        "status": status,
        "subscription_id": sub_id,
        "razorpay_plan_id": plan_id,
        "period": fields.get("period"),
    }
    if "renewsAt" in fields:
        kwargs["renews_at"] = fields["renewsAt"]
    if "startedAt" in fields:
        kwargs["started_at"] = fields["startedAt"]
    if clear_schedule:
        kwargs["cancel_at_period_end"] = False
        kwargs["cancelled_at"] = None
        kwargs["access_until"] = None
    if cancel_at_period_end is not None:
        kwargs["cancel_at_period_end"] = cancel_at_period_end
    if cancelled_at is not _UNSET:
        kwargs["cancelled_at"] = cancelled_at
    if access_until is not _UNSET:
        kwargs["access_until"] = access_until
    _subscription_write(uid, **kwargs)


def _stored_subscription(uid: str) -> dict[str, Any]:
    snap = _db().collection("Users").document(uid).get()
    if not getattr(snap, "exists", False):
        return {}
    data = snap.to_dict() if callable(getattr(snap, "to_dict", None)) else None
    if not isinstance(data, dict):
        return {}
    subscription = data.get("subscription")
    return subscription if isinstance(subscription, dict) else {}


def _require_auth_uid(req: https_fn.CallableRequest) -> str:
    if not req.auth or not req.auth.uid:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.UNAUTHENTICATED,
            "Sign in required",
        )
    return req.auth.uid


def _require_razorpay_keys() -> tuple[str, str]:
    key_id, key_secret = _razorpay_keys()
    if not key_id or not key_secret:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            "Payments not configured yet",
        )
    return key_id, key_secret


def _assert_subscription_owner(entity: dict[str, Any], uid: str) -> None:
    notes = entity.get("notes") or {}
    note_uid = str(notes.get("firebaseUid") or "").strip()
    if note_uid != uid:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.PERMISSION_DENIED,
            "Subscription does not belong to this account",
        )


def _razorpay_error_text(response: requests.Response) -> str:
    try:
        payload = response.json()
    except ValueError:
        return ""
    if not isinstance(payload, dict):
        return ""
    error = payload.get("error")
    if isinstance(error, dict):
        return str(error.get("description") or error.get("reason") or "").strip()
    return str(payload.get("description") or "").strip()


def _is_final_cycle_cancel_error(message: str) -> bool:
    lower = message.lower()
    return any(
        phrase in lower
        for phrase in (
            "final cycle",
            "last cycle",
            "last billing cycle",
            "cannot cancel at cycle end",
            "can't cancel at cycle end",
            "cancel_at_cycle_end",
        )
    )


def _is_no_cycle_error(message: str) -> bool:
    lower = message.lower()
    return any(
        phrase in lower
        for phrase in (
            "no billing cycle",
            "not cancellable",
            "created status",
            "authenticated state",
        )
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
    stored = _stored_subscription(uid)
    stored_plan = str(stored.get("plan") or "").strip().lower()
    stored_status = str(stored.get("status") or "").strip().lower()
    stored_id = str(stored.get("razorpaySubscriptionId") or "").strip()
    stored_plan_id = str(stored.get("razorpayPlanId") or "").strip()
    if stored_plan == "pro":
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            "You are already on Pro",
        )
    if stored_status == "pending" and stored_id:
        if stored_plan_id and stored_plan_id != plan_id:
            raise https_fn.HttpsError(
                https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
                "A payment is still pending. Finish or restore that checkout first.",
            )
        return {
            "configured": True,
            "subscriptionId": stored_id,
            "keyId": key_id,
            "planId": stored_plan_id or plan_id,
            "period": str(stored.get("period") or plan.get("period") or "")
            .strip()
            .lower(),
        }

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

    rz_status = str(entity.get("status") or "").strip()
    mapped = _plan_status_from_razorpay(rz_status)

    if mapped is None:
        current_plan = str(stored.get("plan") or "free").strip() or "free"
        current_status = str(stored.get("status") or "pending").strip() or "pending"
        return {"plan": current_plan, "status": current_status}

    plan, status = mapped
    plan_id = str(entity.get("plan_id") or "").strip()
    period = _plan_period_for_id(plan_id) if plan_id else ""
    now = _server_now()
    access_until = _access_until_from_entity(entity)
    scheduled = bool(stored.get("cancelAtPeriodEnd"))

    # Cycle-end cancel leaves Razorpay status active until current_end.
    # A cancelled status with time left must not drop Pro immediately.
    if rz_status.lower() == "cancelled" and _period_still_open(access_until, now):
        plan, status = "pro", "active"
        scheduled = True
    elif rz_status.lower() in {"active", "authenticated"} and scheduled:
        plan, status = "pro", "active"

    if plan == "pro" and scheduled and _period_still_open(access_until, now):
        _write_from_entity(
            uid,
            entity,
            plan="pro",
            status="active",
            period=period or None,
            cancel_at_period_end=True,
            cancelled_at=_as_datetime(stored.get("cancelledAt")) or now,
            access_until=access_until,
        )
        return {"plan": "pro", "status": "active"}

    if plan == "pro":
        _write_from_entity(
            uid,
            entity,
            plan="pro",
            status="active",
            period=period or None,
            clear_schedule=not scheduled,
            cancel_at_period_end=False if not scheduled else None,
        )
        return {"plan": "pro", "status": "active"}

    _write_from_entity(
        uid,
        entity,
        plan=plan,
        status=status,
        period=period or None,
        cancel_at_period_end=False,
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

    stored = _stored_subscription(uid)
    stored_id = str(stored.get("razorpaySubscriptionId") or "").strip()
    same_subscription = bool(sub_id) and stored_id == sub_id
    scheduled = same_subscription and bool(stored.get("cancelAtPeriodEnd"))
    now = _server_now()
    access_until = _access_until_from_entity(entity)

    if event_name in {"subscription.activated", "subscription.charged"}:
        if scheduled and _period_still_open(access_until, now):
            _write_from_entity(
                uid,
                entity,
                plan="pro",
                status="active",
                period=period or None,
                cancel_at_period_end=True,
                cancelled_at=_as_datetime(stored.get("cancelledAt")) or now,
                access_until=access_until,
            )
        else:
            _write_from_entity(
                uid,
                entity,
                plan="pro",
                status="active",
                period=period or None,
                clear_schedule=True,
            )
    elif event_name == "subscription.cancelled":
        if _period_still_open(access_until, now):
            _write_from_entity(
                uid,
                entity,
                plan="pro",
                status="active",
                period=period or None,
                cancel_at_period_end=True,
                cancelled_at=_as_datetime(stored.get("cancelledAt")) or now,
                access_until=access_until,
            )
        else:
            _write_from_entity(
                uid,
                entity,
                plan="free",
                status="cancelled",
                period=period or None,
                cancel_at_period_end=False,
                cancelled_at=_as_datetime(stored.get("cancelledAt")) or now,
                access_until=access_until,
            )
    elif event_name == "subscription.halted":
        _write_from_entity(
            uid,
            entity,
            plan="free",
            status="cancelled",
            period=period or None,
            cancel_at_period_end=False,
        )
    elif event_name == "subscription.completed":
        _write_from_entity(
            uid,
            entity,
            plan="free",
            status="expired",
            period=period or None,
            cancel_at_period_end=False,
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


def _period_for_entity(entity: dict[str, Any], stored: dict[str, Any]) -> str:
    plan_id = str(entity.get("plan_id") or "").strip()
    if plan_id:
        period = _plan_period_for_id(plan_id)
        if period:
            return period
    return str(stored.get("period") or "").strip().lower()


def _sync_owned_subscription(
    uid: str, entity: dict[str, Any], stored: dict[str, Any]
) -> dict[str, Any]:
    """Write Razorpay state and return the billing fields the app should show."""
    rz_status = str(entity.get("status") or "").strip().lower()
    now = _server_now()
    access_until = _access_until_from_entity(entity)
    period = _period_for_entity(entity, stored)
    scheduled = bool(stored.get("cancelAtPeriodEnd"))
    cancelled_at = _as_datetime(stored.get("cancelledAt"))

    if rz_status == "halted":
        _write_from_entity(
            uid,
            entity,
            plan="free",
            status="cancelled",
            period=period or None,
            cancel_at_period_end=False,
        )
        plan, status, scheduled = "free", "cancelled", False
    elif rz_status == "completed" or (
        rz_status == "cancelled" and not _period_still_open(access_until, now)
    ):
        expired = rz_status == "completed"
        _write_from_entity(
            uid,
            entity,
            plan="free",
            status="expired" if expired else "cancelled",
            period=period or None,
            cancel_at_period_end=False,
            cancelled_at=cancelled_at or now,
            access_until=access_until,
        )
        plan = "free"
        status = "expired" if expired else "cancelled"
        scheduled = False
    elif rz_status in {"active", "authenticated", "cancelled"}:
        if scheduled or rz_status == "cancelled":
            scheduled = True
            cancelled_at = cancelled_at or now
            _write_from_entity(
                uid,
                entity,
                plan="pro",
                status="active",
                period=period or None,
                cancel_at_period_end=True,
                cancelled_at=cancelled_at,
                access_until=access_until,
            )
        else:
            _write_from_entity(
                uid,
                entity,
                plan="pro",
                status="active",
                period=period or None,
                clear_schedule=True,
            )
        plan, status = "pro", "active"
    else:
        plan = str(stored.get("plan") or "free").strip() or "free"
        status = str(stored.get("status") or "pending").strip() or "pending"

    started_at = _started_at_from_entity(entity) or _as_datetime(
        stored.get("startedAt")
    )
    renews_at = _renews_at_from_entity(entity) or _as_datetime(stored.get("renewsAt"))
    blocked, available_at = _start_day_blocks_cancel(started_at, now)
    can_cancel = (
        plan == "pro"
        and status == "active"
        and not scheduled
        and not blocked
        and rz_status in {"active", "authenticated"}
    )
    return {
        "plan": plan,
        "status": status,
        "period": period or None,
        "razorpaySubscriptionId": str(entity.get("id") or "").strip() or None,
        "renewsAt": _iso(renews_at),
        "startedAt": _iso(started_at),
        "cancelledAt": _iso(cancelled_at) if scheduled else None,
        "accessUntil": _iso(access_until if scheduled else None),
        "cancelAtPeriodEnd": scheduled,
        "canCancel": can_cancel,
        "cancelAvailableAt": _iso(available_at) if blocked and plan == "pro" else None,
        "cancelBlockedReason": "start_day"
        if blocked and plan == "pro" and not scheduled
        else None,
        "serverNow": _iso(now),
    }


def _empty_billing_payload(stored: dict[str, Any]) -> dict[str, Any]:
    now = _server_now()
    plan = str(stored.get("plan") or "free").strip() or "free"
    status = str(stored.get("status") or "active").strip() or "active"
    return {
        "plan": plan,
        "status": status,
        "period": str(stored.get("period") or "").strip() or None,
        "razorpaySubscriptionId": str(stored.get("razorpaySubscriptionId") or "").strip()
        or None,
        "renewsAt": _iso(_as_datetime(stored.get("renewsAt"))),
        "startedAt": _iso(_as_datetime(stored.get("startedAt"))),
        "cancelledAt": _iso(_as_datetime(stored.get("cancelledAt"))),
        "accessUntil": _iso(_as_datetime(stored.get("accessUntil"))),
        "cancelAtPeriodEnd": bool(stored.get("cancelAtPeriodEnd")),
        "canCancel": False,
        "cancelAvailableAt": None,
        "cancelBlockedReason": None,
        "serverNow": _iso(now),
    }


def _owned_subscription_entity(uid: str) -> tuple[dict[str, Any], dict[str, Any]]:
    stored = _stored_subscription(uid)
    subscription_id = str(stored.get("razorpaySubscriptionId") or "").strip()
    if not subscription_id:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            "No subscription to manage",
        )
    key_id, key_secret = _require_razorpay_keys()
    entity = _fetch_razorpay_subscription(
        subscription_id, key_id=key_id, key_secret=key_secret
    )
    _assert_subscription_owner(entity, uid)
    return stored, entity


def refresh_razorpay_subscription_handler(
    req: https_fn.CallableRequest,
) -> dict[str, Any]:
    uid = _require_auth_uid(req)
    # Device clocks are ignored. Cancel availability uses _server_now only.
    stored = _stored_subscription(uid)
    subscription_id = str(stored.get("razorpaySubscriptionId") or "").strip()
    if not subscription_id:
        return _empty_billing_payload(stored)
    _require_razorpay_keys()
    stored, entity = _owned_subscription_entity(uid)
    return _sync_owned_subscription(uid, entity, stored)


def cancel_razorpay_subscription_handler(
    req: https_fn.CallableRequest,
) -> dict[str, Any]:
    uid = _require_auth_uid(req)
    # Ignore any client-supplied time. The start-day lock uses the function clock.
    stored, entity = _owned_subscription_entity(uid)
    if str(stored.get("plan") or "") != "pro" or str(stored.get("status") or "") != "active":
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            "Only an active Pro subscription can be cancelled",
        )
    if stored.get("cancelAtPeriodEnd"):
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            "Cancellation is already scheduled for the end of this billing period",
        )

    rz_status = str(entity.get("status") or "").strip().lower()
    if rz_status in {"cancelled", "expired", "completed", "halted"}:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            "This subscription can no longer be cancelled",
        )
    if rz_status not in {"active", "authenticated"}:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            "This subscription has no billing cycle to cancel yet",
        )

    now = _server_now()
    started_at = _started_at_from_entity(entity) or _as_datetime(stored.get("startedAt"))
    blocked, available_at = _start_day_blocks_cancel(started_at, now)
    if blocked:
        when = _iso(available_at) or ""
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            f"Cancellation opens on the next billing day ({when})",
        )

    access_until = _access_until_from_entity(entity)
    key_id, key_secret = _require_razorpay_keys()
    subscription_id = str(entity.get("id") or stored.get("razorpaySubscriptionId") or "").strip()
    response = requests.post(
        f"https://api.razorpay.com/v1/subscriptions/{subscription_id}/cancel",
        json={"cancel_at_cycle_end": True},
        auth=(key_id, key_secret),
        timeout=30,
    )
    no_further_charge = False
    if response.status_code >= 400:
        message = _razorpay_error_text(response)
        if _is_final_cycle_cancel_error(message) and _period_still_open(
            access_until, now
        ):
            no_further_charge = True
        elif _is_no_cycle_error(message):
            raise https_fn.HttpsError(
                https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
                "This subscription has no billing cycle to cancel yet",
            )
        elif "already" in message.lower() and "cancel" in message.lower():
            raise https_fn.HttpsError(
                https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
                "This subscription is already cancelled",
            )
        else:
            raise https_fn.HttpsError(
                https_fn.FunctionsErrorCode.INTERNAL,
                "Could not cancel subscription",
            )
    else:
        payload = response.json()
        if isinstance(payload, dict):
            access_until = _access_until_from_entity(payload) or access_until

    period = _period_for_entity(entity, stored)
    _write_from_entity(
        uid,
        entity,
        plan="pro",
        status="active",
        period=period or None,
        cancel_at_period_end=True,
        cancelled_at=now,
        access_until=access_until,
    )
    return {
        "plan": "pro",
        "status": "active",
        "cancelAtPeriodEnd": True,
        "cancelledAt": _iso(now),
        "accessUntil": _iso(access_until),
        "renewsAt": _iso(_renews_at_from_entity(entity)),
        "noFurtherCharge": no_further_charge,
        "serverNow": _iso(now),
    }


def list_razorpay_invoices_handler(req: https_fn.CallableRequest) -> dict[str, Any]:
    uid = _require_auth_uid(req)
    stored = _stored_subscription(uid)
    subscription_id = str(stored.get("razorpaySubscriptionId") or "").strip()
    if not subscription_id:
        return {"invoices": []}

    key_id, key_secret = _require_razorpay_keys()
    entity = _fetch_razorpay_subscription(
        subscription_id, key_id=key_id, key_secret=key_secret
    )
    _assert_subscription_owner(entity, uid)

    response = requests.get(
        "https://api.razorpay.com/v1/invoices",
        params={"subscription_id": subscription_id, "count": 100},
        auth=(key_id, key_secret),
        timeout=30,
    )
    if response.status_code >= 400:
        raise https_fn.HttpsError(
            https_fn.FunctionsErrorCode.INTERNAL,
            "Could not load invoices",
        )
    payload = response.json()
    items = payload.get("items") if isinstance(payload, dict) else None
    invoices: list[dict[str, Any]] = []
    if isinstance(items, list):
        for item in items:
            if not isinstance(item, dict):
                continue
            item_sub = str(item.get("subscription_id") or "").strip()
            if item_sub and item_sub != subscription_id:
                continue
            invoices.append(
                {
                    "id": str(item.get("id") or "").strip(),
                    "status": str(item.get("status") or "").strip(),
                    "amount": int(item.get("amount") or 0),
                    "currency": str(item.get("currency") or "INR").strip() or "INR",
                    "paidAt": _iso(_unix_to_datetime(item.get("paid_at"))),
                    "issuedAt": _iso(
                        _unix_to_datetime(item.get("issued_at") or item.get("date"))
                    ),
                    "shortUrl": str(item.get("short_url") or "").strip() or None,
                }
            )
    return {"invoices": invoices}


@https_fn.on_call(
    secrets=["RAZORPAY_KEY_ID", "RAZORPAY_KEY_SECRET", "RAZORPAY_PLAN_ID"],
)
def refresh_razorpay_subscription(req: https_fn.CallableRequest) -> dict[str, Any]:
    return refresh_razorpay_subscription_handler(req)


@https_fn.on_call(
    secrets=["RAZORPAY_KEY_ID", "RAZORPAY_KEY_SECRET", "RAZORPAY_PLAN_ID"],
)
def cancel_razorpay_subscription(req: https_fn.CallableRequest) -> dict[str, Any]:
    return cancel_razorpay_subscription_handler(req)


@https_fn.on_call(
    secrets=["RAZORPAY_KEY_ID", "RAZORPAY_KEY_SECRET"],
)
def list_razorpay_invoices(req: https_fn.CallableRequest) -> dict[str, Any]:
    return list_razorpay_invoices_handler(req)
