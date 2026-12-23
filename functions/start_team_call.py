"""Callable: start a team call (1:1, selected members, or entire team)."""

from __future__ import annotations

import time
from typing import Any

from firebase_admin import firestore
from firebase_functions import https_fn

_TEAM_LEAD_LABEL = "team lead"
_WORKSPACE_ADMIN_LABELS = frozenset({"workspace admin", "admin", "owner"})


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


def _parse_github_ids(raw: Any) -> list[int]:
    if raw is None:
        return []
    if isinstance(raw, (list, tuple)):
        out: list[int] = []
        for item in raw:
            gid = _parse_github_id(item)
            if gid is not None:
                out.append(gid)
        return out
    gid = _parse_github_id(raw)
    return [gid] if gid is not None else []


def _load_user_profile(db: Any, uid: str) -> dict[str, Any] | None:
    snap = db.collection("Users").document(uid).get()
    if not snap.exists:
        return None
    data = snap.to_dict() or {}
    data["_doc_id"] = snap.id
    return data


def _avatar_url(profile: dict[str, Any] | None, member: dict[str, Any] | None = None) -> str:
    for source in (profile or {}, member or {}):
        for key in ("avatarUrl", "avatar_url", "memberAvatarUrl"):
            value = str(source.get(key) or "").strip()
            if value:
                return value
    return ""


def _caller_is_workspace_member(db: Any, workspace_id: str, github_id: int) -> bool:
    snap = db.collection("Workspaces").document(workspace_id).get()
    if not snap.exists:
        return False
    member_uids = snap.to_dict().get("memberUids") or []
    gid = str(github_id)
    return any(str(x) == gid for x in member_uids)


def _is_workspace_admin(db: Any, workspace_id: str, github_id: int) -> bool:
    snap = db.collection("Workspaces").document(workspace_id).get()
    if not snap.exists:
        return False
    data = snap.to_dict() or {}
    gid = str(github_id)
    if str(data.get("Admin Id") or data.get("adminId") or "").strip() == gid:
        return True
    admin_uids = data.get("adminUids") or []
    return any(str(x) == gid for x in admin_uids)


def _team_doc(db: Any, workspace_id: str, team_id: str) -> dict[str, Any] | None:
    snap = (
        db.collection("Workspaces")
        .document(workspace_id)
        .collection("Teams")
        .document(team_id)
        .get()
    )
    if not snap.exists:
        return None
    return snap.to_dict() or {}


def _is_team_lead_on_team(team_data: dict[str, Any], github_id: int, username: str) -> bool:
    gid = str(github_id)
    leads = team_data.get("team lead ids") or team_data.get("teamLeadIds") or []
    if any(str(x) == gid for x in leads):
        return True
    uname = username.strip().lower()
    if uname:
        return any(str(x).strip().lower() == uname for x in leads)
    return False


def _member_doc(
    db: Any, workspace_id: str, github_id: int
) -> dict[str, Any] | None:
    member_id = str(github_id)
    snap = (
        db.collection("Workspaces")
        .document(workspace_id)
        .collection("Members")
        .document(member_id)
        .get()
    )
    if not snap.exists:
        return None
    return snap.to_dict() or {}


def _caller_can_initiate_call(
    db: Any,
    workspace_id: str,
    team_id: str,
    caller_github_id: int,
    caller_profile: dict[str, Any],
) -> bool:
    if _is_workspace_admin(db, workspace_id, caller_github_id):
        return True
    team_data = _team_doc(db, workspace_id, team_id) or {}
    username = (
        (caller_profile.get("githubUsername") or caller_profile.get("github_username") or "")
        .strip()
    )
    if _is_team_lead_on_team(team_data, caller_github_id, username):
        return True
    member = _member_doc(db, workspace_id, caller_github_id) or {}
    team_roles = member.get("team_roles") or {}
    role_raw = (team_roles.get(team_id) or member.get("role") or "").strip().lower()
    if role_raw in _WORKSPACE_ADMIN_LABELS:
        return True
    return _TEAM_LEAD_LABEL in role_raw


def _callee_on_team(
    db: Any,
    workspace_id: str,
    team_id: str,
    callee_github_id: int,
) -> bool:
    member = _member_doc(db, workspace_id, callee_github_id)
    if member is None:
        return False
    team_ids = member.get("team_ids") or []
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


def _display_name_for_member(member: dict[str, Any], github_id: int) -> str:
    name = (member.get("memberName") or member.get("displayName") or "").strip()
    if name:
        return name
    gh = (member.get("githubUsername") or member.get("github_username") or "").strip()
    if gh:
        return gh
    return f"GitHub user {github_id}"


def _team_member_github_ids(db: Any, workspace_id: str, team_id: str) -> list[int]:
    snaps = (
        db.collection("Workspaces")
        .document(workspace_id)
        .collection("Members")
        .where("team_ids", "array_contains", team_id)
        .stream()
    )
    out: list[int] = []
    for snap in snaps:
        gid = _parse_github_id(snap.id)
        if gid is not None:
            out.append(gid)
    return out


def issue_start_team_call(req: https_fn.CallableRequest) -> dict[str, Any]:
    if not req.auth:
        raise https_fn.HttpsError("unauthenticated", "Sign in required.")

    data = req.data or {}
    workspace_id = (data.get("workspaceId") or "").strip()
    team_id = (data.get("teamId") or "").strip()
    media = (data.get("mediaType") or "voice").strip().lower()
    invite_mode = (data.get("inviteMode") or "one_to_one").strip().lower()
    team_display = (data.get("teamDisplayName") or "").strip()

    callee_gid_single = _parse_github_id(data.get("calleeGithubId"))
    callee_gids = _parse_github_ids(data.get("calleeGithubIds"))
    if callee_gid_single is not None and not callee_gids:
        callee_gids = [callee_gid_single]

    callee_display = (data.get("calleeDisplayName") or "").strip()

    if not workspace_id or not team_id:
        return _error("invalid_argument", "workspaceId and teamId are required.")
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

    if not _caller_is_workspace_member(db, workspace_id, caller_gid):
        return _error("not_a_member", "You are not a member of this workspace.")

    if not _caller_can_initiate_call(
        db, workspace_id, team_id, caller_gid, caller_profile
    ):
        return _error(
            "not_authorized",
            "Only workspace admins and team leads can start calls.",
        )

    if invite_mode == "entire_team":
        callee_gids = [
            gid
            for gid in _team_member_github_ids(db, workspace_id, team_id)
            if gid != caller_gid
        ]
    elif invite_mode in ("selected", "selected_members"):
        invite_mode = "selected"
    else:
        invite_mode = "one_to_one"
        if callee_gid_single is not None:
            callee_gids = [callee_gid_single]

    if not callee_gids:
        return _error("invalid_argument", "Select at least one teammate to call.")

    callee_gids = list(dict.fromkeys(callee_gids))

    if caller_gid in callee_gids and len(callee_gids) == 1:
        return _error("self_call", "You cannot call yourself.")

    callee_gids = [gid for gid in callee_gids if gid != caller_gid]
    if not callee_gids:
        return _error("self_call", "You cannot call yourself.")

    invitee_uids: list[str] = []
    invitee_names: list[str] = []
    invitee_avatars: list[str] = []

    for gid in callee_gids:
        if not _callee_on_team(db, workspace_id, team_id, gid):
            return _error("callee_not_on_team", "One or more teammates are not on this team.")
        uid = _firebase_uid_for_github_id(db, gid)
        if uid is None:
            continue
        member = _member_doc(db, workspace_id, gid) or {}
        invitee_uids.append(uid)
        invitee_avatars.append(_avatar_url(_load_user_profile(db, uid), member))
        if len(callee_gids) == 1 and callee_display:
            invitee_names.append(callee_display)
        else:
            invitee_names.append(_display_name_for_member(member, gid))

    if not invitee_uids:
        return {"status": "no_invitees_on_app"}

    caller_name = (
        (caller_profile.get("displayName") or "").strip()
        or (caller_profile.get("githubUsername") or "").strip()
        or "Someone"
    )

    primary_uid = invitee_uids[0]
    primary_name = invitee_names[0] if invitee_names else callee_display or "Teammate"
    primary_avatar = invitee_avatars[0] if invitee_avatars else ""
    caller_avatar = _avatar_url(caller_profile)

    if invite_mode == "entire_team":
        callee_name = team_display or "Team call"
    elif len(invitee_uids) > 1:
        callee_name = team_display or f"{len(invitee_uids)} teammates"
    else:
        callee_name = primary_name

    channel_name = f"team_{team_id}_{int(time.time() * 1000)}"
    call_payload: dict[str, Any] = {
        "workspaceId": workspace_id,
        "teamId": team_id,
        "channelName": channel_name,
        "callerUid": caller_uid,
        "callerName": caller_name,
        "callerAvatarUrl": caller_avatar,
        "calleeUid": primary_uid,
        "calleeName": callee_name,
        "calleeAvatarUrl": primary_avatar,
        "inviteeUids": invitee_uids,
        "inviteeNames": invitee_names,
        "inviteeAvatarUrls": invitee_avatars,
        "inviteMode": invite_mode,
        "mediaType": media,
        "status": "ringing",
        "participantResponses": {},
        "createdAt": firestore.SERVER_TIMESTAMP,
    }
    if team_display:
        call_payload["teamDisplayName"] = team_display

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
        "callerAvatarUrl": caller_avatar,
        "calleeUid": primary_uid,
        "calleeName": callee_name,
        "calleeAvatarUrl": primary_avatar,
        "inviteeUids": invitee_uids,
        "inviteeNames": invitee_names,
        "inviteeAvatarUrls": invitee_avatars,
        "inviteMode": invite_mode,
        "teamDisplayName": team_display,
        "mediaType": media,
    }


@https_fn.on_call()
def start_team_call(req: https_fn.CallableRequest) -> dict:
    return issue_start_team_call(req)