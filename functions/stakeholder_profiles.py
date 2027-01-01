"""Callable: Google profile fields for stakeholders who already responded."""

from __future__ import annotations

from typing import Any

from firebase_admin import auth, firestore
from firebase_functions import https_fn


def _caller_is_workspace_admin(uid: str, workspace_id: str) -> bool:
    db = firestore.client()
    user_snap = db.collection("Users").document(uid).get()
    if not user_snap.exists:
        return False
    github_id = str((user_snap.to_dict() or {}).get("githubId") or "").strip()
    if not github_id:
        return False

    workspace_snap = db.collection("Workspaces").document(workspace_id).get()
    if not workspace_snap.exists:
        return False
    data = workspace_snap.to_dict() or {}
    if str(data.get("Admin Id") or "").strip() == github_id:
        return True
    admins = data.get("adminUids") or []
    return any(str(item).strip() == github_id for item in admins)


def _responded_stakeholders(workspace_id: str) -> list[dict[str, Any]]:
    docs = (
        firestore.client()
        .collection("Workspaces")
        .document(workspace_id)
        .collection("Stakeholders")
        .stream()
    )
    stakeholders: list[dict[str, Any]] = []
    for doc in docs:
        data = doc.to_dict() or {}
        stakeholders.append(
            {
                "id": doc.id,
                "status": str(data.get("status") or "").strip().lower(),
                "linkedAuthUid": str(data.get("linkedAuthUid") or "").strip(),
            }
        )
    return stakeholders


def _auth_profile(uid: str) -> Any | None:
    if not uid:
        return None
    try:
        return auth.get_user(uid)
    except Exception:
        return None


def list_stakeholder_profiles_handler(req: https_fn.CallableRequest) -> dict[str, Any]:
    if not req.auth or not getattr(req.auth, "uid", None):
        raise https_fn.HttpsError("unauthenticated", "Unauthenticated. Sign in required.")

    data = req.data if isinstance(req.data, dict) else {}
    workspace_id = str(data.get("workspaceId") or "").strip()
    if not workspace_id:
        raise https_fn.HttpsError("invalid-argument", "workspaceId is required.")

    if not _caller_is_workspace_admin(req.auth.uid, workspace_id):
        raise https_fn.HttpsError(
            "permission-denied",
            "Only workspace admins can view stakeholder profiles.",
        )

    profiles: list[dict[str, str]] = []
    for stakeholder in _responded_stakeholders(workspace_id):
        status = str(stakeholder.get("status") or "")
        if status not in {"accepted", "rejected"}:
            continue
        stakeholder_id = str(stakeholder.get("id") or "").strip()
        if not stakeholder_id:
            continue
        record = _auth_profile(str(stakeholder.get("linkedAuthUid") or ""))
        profiles.append(
            {
                "stakeholderId": stakeholder_id,
                "displayName": str(getattr(record, "display_name", "") or ""),
                "photoUrl": str(getattr(record, "photo_url", "") or ""),
            }
        )
    return {"profiles": profiles}


@https_fn.on_call()
def list_stakeholder_profiles(req: https_fn.CallableRequest) -> dict[str, Any]:
    return list_stakeholder_profiles_handler(req)
