"""On-demand reconciliation of Firestore tasks with GitHub for a team repo."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

from github_app import client as gh_client
from github_app.issue_ops import EXPIRED_APP, MISSING_APP, read_pull_request
from github_app.installation_store import (
    INSTALLATION_FIELD,
    REPO_STATUS_CONNECTED,
    repo_is_accessible,
)
from github_webhook.domain.issue_sync import build_issue_task_patch
from github_webhook.domain.pr_sync import (
    build_pr_task_patch,
    issue_numbers_for_pr,
    task_accepts_pull_request_update,
)


def installation_error_message(kind: str | None) -> str:
    if kind == "expired":
        return EXPIRED_APP
    return MISSING_APP


def _parse_repo(full_name: str) -> tuple[str, str]:
    parts = (full_name or "").split("/", 1)
    if len(parts) != 2:
        raise ValueError(f"Invalid repository full name: {full_name}")
    return parts[0], parts[1]


def sync_team_repository(
    db: Any,
    *,
    workspace_id: str,
    team_id: str,
) -> dict[str, Any]:
    ws = db.collection("Workspaces").document(workspace_id).get()
    if not ws.exists:
        raise ValueError("Workspace not found")
    ws_data = ws.to_dict() or {}
    installation = ws_data.get(INSTALLATION_FIELD) or {}
    installation_id = installation.get("installationId")
    if not installation_id:
        raise ValueError(installation_error_message(None))

    team_snap = (
        db.collection("Workspaces")
        .document(workspace_id)
        .collection("Teams")
        .document(str(team_id))
        .get()
    )
    if not team_snap.exists:
        raise ValueError("Team not found")
    team = team_snap.to_dict() or {}
    repo_full_name = str(team.get("linked repo full name") or "").strip()
    repo_id_raw = team.get("linked repo id")
    repo_id: int | None = None
    if repo_id_raw is not None:
        try:
            repo_id = int(repo_id_raw)
        except (TypeError, ValueError):
            repo_id = None
    if not repo_full_name:
        raise ValueError("Team has no linked repository")

    if not repo_is_accessible(
        installation,
        repo_full_name=repo_full_name,
        repo_id=repo_id,
    ):
        team_snap.reference.set(
            {
                "github repo connection status": "no_access",
                "updated at": datetime.now(timezone.utc).isoformat(),
            },
            merge=True,
        )
        raise ValueError("Repository is not accessible to the GitHub App installation")

    owner, repo = _parse_repo(repo_full_name)
    try:
        token = gh_client.get_installation_access_token(int(installation_id))
    except Exception as exc:
        raise ValueError(installation_error_message("expired")) from exc

    tasks_ref = team_snap.reference.collection("Tasks")
    updated = 0
    for task_doc in tasks_ref.stream():
        data = task_doc.to_dict() or {}
        number_raw = task_doc.id
        try:
            issue_number = int(number_raw)
        except ValueError:
            continue
        issue = gh_client.fetch_issue(owner, repo, issue_number, token=token)
        action = "closed" if issue.get("state") == "closed" else "reopened"
        patch, activity = build_issue_task_patch(action=action, issue=issue)
        tasks_ref.document(task_doc.id).set(patch, merge=True)
        tasks_ref.document(task_doc.id).collection("Activities").add(activity)
        updated += 1

        latest = tasks_ref.document(task_doc.id).get().to_dict() or {}
        if not task_accepts_pull_request_update(latest.get("state")):
            continue

        pulls = [p for p in [issue] if issue.get("pull_request")]
        if not pulls:
            for pr_issue in gh_client.list_pulls_for_issue(
                owner, repo, issue_number, token=token
            ):
                pulls.append(pr_issue)
        for pr_issue in pulls:
            pr_number = pr_issue.get("number")
            if pr_number:
                fetched = read_pull_request(
                    workspace=ws_data,
                    owner=owner,
                    repo=repo,
                    pull_number=int(pr_number),
                    get_token=lambda _installation_id, current=token: current,
                    get_pull=gh_client.fetch_pull,
                )
                if not fetched.ok:
                    raise ValueError(fetched.error or installation_error_message("expired"))
                if isinstance(fetched.payload, dict):
                    pr_issue = fetched.payload
            pr_numbers = issue_numbers_for_pr(pr_issue)
            if issue_number not in pr_numbers and pr_issue.get("number"):
                continue
            pr_patch, pr_activity = build_pr_task_patch(
                action="synchronize",
                pr=pr_issue,
            )
            tasks_ref.document(task_doc.id).set(pr_patch, merge=True)
            tasks_ref.document(task_doc.id).collection("Activities").add(pr_activity)

    team_snap.reference.set(
        {
            "github repo connection status": REPO_STATUS_CONNECTED,
            "updated at": datetime.now(timezone.utc).isoformat(),
        },
        merge=True,
    )
    return {"updated": updated, "teamId": team_id, "workspaceId": workspace_id}