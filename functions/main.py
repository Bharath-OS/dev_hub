"""GitHub webhook receiver for DevHub task sync.

Configure GitHub repo webhook:
  Payload URL: https://<region>-<project>.cloudfunctions.net/github_webhook
  Content type: application/json
  Secret: same value as GITHUB_WEBHOOK_SECRET env / Firebase param
  Events: Pull requests, Pull request reviews (optional)

On PR opened/reopened/closed referencing an issue (Fixes/Closes #N):
  - finds Workspaces/*/Teams with matching linked repo
  - updates Tasks/{N} linked_pr + state
  - appends Tasks/{N}/Activities doc
"""

from __future__ import annotations

import hashlib
import hmac
import os
import re
from datetime import datetime, timezone
from typing import Any

from firebase_admin import firestore, initialize_app
from firebase_functions import https_fn, options

initialize_app()

# Register Firestore notification triggers (must import after initialize_app).
from notifications import (  # noqa: E402,F401
    on_member_team_added,
    on_task_completed,
    on_task_created,
    on_workspace_invitation_created,
)

# Closing keywords from GitHub docs.
_ISSUE_REF_RE = re.compile(
    r"(?i)\b(?:close[sd]?|fix(?:e[sd])?|resolve[sd]?)\s+#(\d+)\b"
)


def _webhook_secret() -> str:
    return os.environ.get("GITHUB_WEBHOOK_SECRET", "").strip()


def _verify_signature(raw_body: bytes, signature_header: str | None) -> bool:
    secret = _webhook_secret()
    if not secret:
        # Fail closed in production when secret is unset.
        return False
    if not signature_header or not signature_header.startswith("sha256="):
        return False
    expected = signature_header.split("=", 1)[1].strip()
    digest = hmac.new(
        secret.encode("utf-8"),
        raw_body,
        hashlib.sha256,
    ).hexdigest()
    return hmac.compare_digest(digest, expected)


def _parse_issue_numbers(title: str, body: str) -> list[int]:
    text = f"{title or ''}\n{body or ''}"
    nums = [int(m) for m in _ISSUE_REF_RE.findall(text)]
    # Preserve order, unique.
    seen: set[int] = set()
    out: list[int] = []
    for n in nums:
        if n not in seen:
            seen.add(n)
            out.append(n)
    return out


def _find_teams_for_repo(db: Any, full_name: str) -> list[tuple[str, str]]:
    """Return list of (workspace_id, team_id) for teams linked to owner/repo."""
    full_name = (full_name or "").strip()
    if not full_name:
        return []

    results: list[tuple[str, str]] = []
    # Prefer collection-group query on Teams. Field names match TeamModel.
    try:
        snaps = (
            db.collection_group("Teams")
            .where("linked repo full name", "==", full_name)
            .stream()
        )
        for doc in snaps:
            parent = doc.reference.parent.parent
            if parent is None:
                continue
            results.append((parent.id, doc.id))
    except Exception:
        # Fallback: scan workspaces (slower; used if index missing).
        for ws in db.collection("Workspaces").stream():
            for team in ws.reference.collection("Teams").stream():
                data = team.to_dict() or {}
                if data.get("linked repo full name") == full_name:
                    results.append((ws.id, team.id))
    return results


def _linked_pr_payload(pr: dict[str, Any]) -> dict[str, Any]:
    user = pr.get("user") or {}
    return {
        "number": pr.get("number"),
        "html_url": pr.get("html_url"),
        "title": pr.get("title") or "",
        "state": pr.get("state") or "open",
        "merged": bool(pr.get("merged")),
        "author_login": user.get("login") or "",
        "updated_at": pr.get("updated_at")
        or datetime.now(timezone.utc).isoformat(),
    }


def _append_activity(
    task_ref: Any,
    *,
    activity_type: str,
    message: str,
    actor_login: str,
    metadata: dict[str, Any] | None = None,
) -> None:
    task_ref.collection("Activities").add(
        {
            "type": activity_type,
            "message": message,
            "actorLogin": actor_login or "github",
            "actorUid": None,
            "metadata": metadata or {},
            "createdAt": datetime.now(timezone.utc).isoformat(),
        }
    )


def _apply_pr_event(
    db: Any,
    *,
    action: str,
    pr: dict[str, Any],
    repo_full_name: str,
) -> int:
    issue_numbers = _parse_issue_numbers(pr.get("title") or "", pr.get("body") or "")
    if not issue_numbers:
        return 0

    teams = _find_teams_for_repo(db, repo_full_name)
    if not teams:
        return 0

    linked = _linked_pr_payload(pr)
    actor = (pr.get("user") or {}).get("login") or "github"
    merged = bool(pr.get("merged"))
    updated = 0

    for workspace_id, team_id in teams:
        for number in issue_numbers:
            task_ref = (
                db.collection("Workspaces")
                .document(workspace_id)
                .collection("Teams")
                .document(team_id)
                .collection("Tasks")
                .document(str(number))
            )
            snap = task_ref.get()
            if not snap.exists:
                continue

            patch: dict[str, Any] = {
                "linked_pr": linked,
                "updated_at": datetime.now(timezone.utc).isoformat(),
                "workspace_id": workspace_id,
                "team_id": team_id,
            }

            activity_type = "prOpened"
            message = f"opened PR #{linked['number']}"
            new_state: str | None = None

            if action in ("opened", "reopened"):
                new_state = "in_review"
                activity_type = "prOpened"
                message = f"opened pull request #{linked['number']}"
            elif action == "closed" and merged:
                new_state = "closed"
                activity_type = "prMerged"
                message = f"merged pull request #{linked['number']}"
            elif action == "closed" and not merged:
                new_state = "open"
                activity_type = "prClosed"
                message = f"closed pull request #{linked['number']} without merge"
            else:
                # synchronize / edited — refresh linked_pr only
                activity_type = "updated"
                message = f"updated pull request #{linked['number']}"

            if new_state is not None:
                patch["state"] = new_state

            task_ref.set(patch, merge=True)
            _append_activity(
                task_ref,
                activity_type=activity_type,
                message=message,
                actor_login=actor,
                metadata={
                    "prNumber": linked["number"],
                    "prUrl": linked["html_url"],
                    "action": action,
                    "merged": merged,
                },
            )
            updated += 1

    return updated


def _apply_review_event(
    db: Any,
    *,
    review: dict[str, Any],
    pr: dict[str, Any],
    repo_full_name: str,
) -> int:
    if (review.get("state") or "").lower() != "approved":
        return 0

    issue_numbers = _parse_issue_numbers(pr.get("title") or "", pr.get("body") or "")
    if not issue_numbers:
        return 0

    teams = _find_teams_for_repo(db, repo_full_name)
    if not teams:
        return 0

    actor = (review.get("user") or {}).get("login") or "github"
    linked = _linked_pr_payload(pr)
    updated = 0

    for workspace_id, team_id in teams:
        for number in issue_numbers:
            task_ref = (
                db.collection("Workspaces")
                .document(workspace_id)
                .collection("Teams")
                .document(team_id)
                .collection("Tasks")
                .document(str(number))
            )
            if not task_ref.get().exists:
                continue
            task_ref.set(
                {
                    "linked_pr": linked,
                    "updated_at": datetime.now(timezone.utc).isoformat(),
                },
                merge=True,
            )
            _append_activity(
                task_ref,
                activity_type="prApproved",
                message=f"approved pull request #{linked['number']}",
                actor_login=actor,
                metadata={
                    "prNumber": linked["number"],
                    "prUrl": linked["html_url"],
                },
            )
            updated += 1
    return updated


@https_fn.on_request(
    cors=options.CorsOptions(cors_origins="*", cors_methods=["post", "get"]),
    memory=options.MemoryOption.MB_256,
)
def github_webhook(req: https_fn.Request) -> https_fn.Response:
    if req.method == "GET":
        return https_fn.Response("DevHub GitHub webhook OK", status=200)

    if req.method != "POST":
        return https_fn.Response("Method not allowed", status=405)

    raw = req.get_data() or b""
    signature = req.headers.get("X-Hub-Signature-256")
    if not _verify_signature(raw, signature):
        return https_fn.Response("Invalid signature", status=401)

    event = req.headers.get("X-GitHub-Event", "")
    payload = req.get_json(silent=True) or {}
    repo = (payload.get("repository") or {}).get("full_name") or ""
    db = firestore.client()

    try:
        if event == "pull_request":
            action = payload.get("action") or ""
            pr = payload.get("pull_request") or {}
            count = _apply_pr_event(
                db,
                action=action,
                pr=pr,
                repo_full_name=repo,
            )
            return https_fn.Response(
                f'{{"ok":true,"updated":{count}}}',
                status=200,
                content_type="application/json",
            )

        if event == "pull_request_review":
            action = payload.get("action") or ""
            if action != "submitted":
                return https_fn.Response('{"ok":true,"skipped":true}', status=200)
            count = _apply_review_event(
                db,
                review=payload.get("review") or {},
                pr=payload.get("pull_request") or {},
                repo_full_name=repo,
            )
            return https_fn.Response(
                f'{{"ok":true,"updated":{count}}}',
                status=200,
                content_type="application/json",
            )

        return https_fn.Response('{"ok":true,"ignored":true}', status=200)
    except Exception as exc:  # noqa: BLE001 — surface to GitHub delivery logs
        return https_fn.Response(f"Webhook error: {exc}", status=500)
