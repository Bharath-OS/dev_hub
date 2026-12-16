"""Callable: start a 1:1 team call (server-side callee lookup + call doc create)."""

from __future__ import annotations

import time
from typing import Any

from firebase_admin import firestore
from firebase_functions import https_fn


def _db() -> Any:
    return firestore.client()


def _error(code: str, message: str) -> dict[str, Any]:
    return {"status": "error", "code": code, "message": message}


def _parse_github_id(raw: Any) -> int | None:
    if raw is None:
        return None
    try:
        return int(str(raw).strip())
    except (TypeError, ValueError):
        return None


def _load_user_profile(db: Any, uid: str) -> dict[str, Any] | None:
    snap = db.collection("Users").document(uid).get()
    if not snap.exists:
        return None
    data = snap.to_dict() or {}
    data["_doc_id"] = snap.id
    return data


def _caller_is_workspace_member(db: Any, workspace_id: str, github_id: int) -> bool:
    snap = db.collection("Workspaces").document(workspace_id).get()
    if not snap.exists:
        return False
    member_uids = snap.to_dict().get("memberUids") or []
    gid = str(github_id)
    return any(str(x) == gid for x in member_uids)


def _callee_on_team(
    db: Any,
    workspace_id: str,
    team_id: str,
    callee_github_id: int,
) -> bool:
    member_id = str(callee_github_id)
    snap = (
        db.collection("Workspaces")
        .document(workspace_id)
        .collection("Members")
        .document(member_id)
        .get()
    )
    if not snap.exists:
        return False
    data = snap.to_dict() or {}
    team_ids = data.get("team_ids") or []
    return any(str(t) == str(team_id) for t in team_ids)


def _firebase_uid_for_github_id(db: Any, github_id: int) -> str | None:
    snaps = (
        db.collection("Users")
        .where("githubId", "==", github_id)
        .limit(1)
        .stream()
    )
    for snap in snaps:
        return snap.id
    return None


def issue_start_team_call(req: https_fn.CallableRequest) -> dict[str, Any]:
    if not req.auth:
        raise https_fn.HttpsError("unauthenticated", "Sign in required.")

    data = req.data or {}
    workspace_id = (data.get("workspaceId") or "").strip()
    team_id = (data.get("teamId") or "").strip()
    callee_gid = _parse_github_id(data.get("calleeGithubId"))
    media = (data.get("mediaType") or "voice").strip().lower()
    callee_display = (data.get("calleeDisplayName") or "").strip()

    if not workspace_id or not team_id or callee_gid is None:
        return _error("invalid_argument", "workspaceId, teamId, and calleeGithubId are required.")
    if media not in ("voice", "video"):
        return _error("invalid_argument", "mediaType must be voice or video.")

    db = _db()
    caller_uid = req.auth.uid
    caller_profile = _load_user_profile(db, caller_uid)
    if caller_profile is None:
        return _error("caller_profile_missing", "Your profile was not found.")

    caller_gid = _parse_github_id(caller_profile.get("githubId"))
    if caller_gid is None:
        return _error("caller_profile_missing", "Your GitHub id is missing from your profile.")

    if caller_gid == callee_gid:
        return _error("self_call", "You cannot call yourself.")

    if not _caller_is_workspace_member(db, workspace_id, caller_gid):
        return _error("not_a_member", "You are not a member of this workspace.")

    if not _callee_on_team(db, workspace_id, team_id, callee_gid):
        return _error("callee_not_on_team", "That person is not on this team.")

    callee_uid = _firebase_uid_for_github_id(db, callee_gid)
    if callee_uid is None:
        return {"status": "callee_not_on_app"}

    caller_name = (
        (caller_profile.get("displayName") or "").strip()
        or (caller_profile.get("githubUsername") or "").strip()
        or "Someone"
    )
    callee_name = callee_display or f"GitHub user {callee_gid}"

    channel_name = f"team_{team_id}_{int(time.time() * 1000)}"
    call_payload = {
        "workspaceId": workspace_id,
        "teamId": team_id,
        "channelName": channel_name,
        "callerUid": caller_uid,
        "callerName": caller_name,
        "calleeUid": callee_uid,
        "calleeName": callee_name,
        "mediaType": media,
        "status": "ringing",
        "createdAt": firestore.SERVER_TIMESTAMP,
    }

    call_ref = (
        db.collection("Workspaces")
        .document(workspace_id)
        .collection("Teams")
        .document(team_id)
        .collection("Calls")
        .document()
    )
    call_ref.set(call_payload)

    return {
        "status": "ok",
        "callId": call_ref.id,
        "channelName": channel_name,
        "workspaceId": workspace_id,
        "teamId": team_id,
        "callerUid": caller_uid,
        "callerName": caller_name,
        "calleeUid": callee_uid,
        "calleeName": callee_name,
        "mediaType": media,
    }


@https_fn.on_call()
def start_team_call(req: https_fn.CallableRequest) -> dict:
    return issue_start_team_call(req)