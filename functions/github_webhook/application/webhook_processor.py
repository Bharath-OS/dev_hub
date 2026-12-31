"""Application service: verify GitHub delivery and sync tasks."""

from __future__ import annotations

import os
from typing import Any

from github_webhook.data.chat_store import ChatStore
from github_webhook.data.task_store import TaskStore
from github_webhook.domain.pr_chat_message import (
    build_pull_request_chat_message,
    should_post_pr_chat,
)
from github_webhook.domain.issue_sync import (
    build_issue_task_patch,
    issue_number_from_payload,
)
from github_webhook.domain.pr_sync import (
    build_pr_task_patch,
    issue_numbers_for_pr,
    task_accepts_pull_request_update,
)
from github_webhook.domain.signature import verify_github_signature


def _repo_id_from_payload(payload: dict[str, Any]) -> int | None:
    repo = payload.get("repository") or {}
    raw = repo.get("id")
    if raw is None:
        return None
    try:
        return int(raw)
    except (TypeError, ValueError):
        return None


class GitHubWebhookProcessor:
    def __init__(
        self,
        *,
        store: TaskStore,
        chat_store: ChatStore | None = None,
        webhook_secret: str | None = None,
    ) -> None:
        self._store = store
        self._chat_store = chat_store
        self._secret = (webhook_secret or os.environ.get("GITHUB_WEBHOOK_SECRET", "")).strip()
        self._db = None

    def handle_delivery(
        self,
        *,
        event: str,
        payload: dict[str, Any],
        raw_body: bytes,
        signature_header: str | None,
    ) -> dict[str, Any]:
        if not verify_github_signature(raw_body, signature_header, self._secret):
            return {"ok": False, "status": 401, "error": "Invalid signature"}

        repo = (payload.get("repository") or {}).get("full_name") or ""
        repo_id = _repo_id_from_payload(payload)

        try:
            if event == "installation":
                return self._handle_installation(
                    action=payload.get("action") or "",
                    payload=payload,
                )

            if event == "installation_repositories":
                return self._handle_installation_repositories(
                    action=payload.get("action") or "",
                    payload=payload,
                )

            if event == "pull_request":
                count = self._apply_pull_request(
                    action=payload.get("action") or "",
                    pr=payload.get("pull_request") or {},
                    sender_login=(payload.get("sender") or {}).get("login"),
                    repo_full_name=repo,
                    repo_id=repo_id,
                )
                return {"ok": True, "status": 200, "updated": count}

            if event == "pull_request_review":
                action = payload.get("action") or ""
                if action != "submitted":
                    return {"ok": True, "status": 200, "skipped": True, "updated": 0}
                count = self._apply_review(
                    review=payload.get("review") or {},
                    pr=payload.get("pull_request") or {},
                    repo_full_name=repo,
                    repo_id=repo_id,
                )
                return {"ok": True, "status": 200, "updated": count}

            if event == "issues":
                count = self._apply_issue(
                    action=payload.get("action") or "",
                    issue=payload.get("issue") or {},
                    repo_full_name=repo,
                    repo_id=repo_id,
                )
                return {"ok": True, "status": 200, "updated": count}

            return {"ok": True, "status": 200, "ignored": True, "updated": 0}
        except Exception as exc:  # noqa: BLE001
            return {"ok": False, "status": 500, "error": str(exc)}

    def _handle_installation(
        self,
        *,
        action: str,
        payload: dict[str, Any],
    ) -> dict[str, Any]:
        from firebase_admin import firestore

        from github_app.installation_events import handle_installation_event

        db = self._db or firestore.client()
        result = handle_installation_event(db, action=action, payload=payload)
        return {"ok": True, "status": 200, **result}

    def _handle_installation_repositories(
        self,
        *,
        action: str,
        payload: dict[str, Any],
    ) -> dict[str, Any]:
        from firebase_admin import firestore

        from github_app.installation_events import (
            handle_installation_repositories_event,
        )

        db = self._db or firestore.client()
        result = handle_installation_repositories_event(
            db,
            action=action,
            payload=payload,
        )
        return {"ok": True, "status": 200, **result}

    def _apply_pull_request(
        self,
        *,
        action: str,
        pr: dict[str, Any],
        repo_full_name: str,
        repo_id: int | None = None,
        sender_login: str | None = None,
    ) -> int:
        issue_numbers = issue_numbers_for_pr(pr)
        if not issue_numbers:
            return 0
        teams = self._store.find_teams_for_repo(repo_full_name, repo_id=repo_id)
        if not teams:
            return 0

        updated = 0
        patch, activity = build_pr_task_patch(action=action, pr=pr)
        author = (pr.get("user") or {}).get("login")
        if activity["type"] == "prMerged":
            actor = (pr.get("merged_by") or {}).get("login") or sender_login
        elif action == "opened":
            actor = author or sender_login
        else:
            actor = sender_login
        for workspace_id, team_id in teams:
            for number in issue_numbers:
                issue_id = str(number)
                if not self._store.task_exists(workspace_id, team_id, issue_id):
                    continue
                if not task_accepts_pull_request_update(
                    self._store.get_task_state(workspace_id, team_id, issue_id)
                ):
                    continue
                self._store.patch_task(
                    workspace_id,
                    team_id,
                    issue_id,
                    patch,
                    workspace_id_field=workspace_id,
                    team_id_field=team_id,
                )
                self._store.append_activity(
                    workspace_id,
                    team_id,
                    issue_id,
                    activity,
                )
                self._post_pr_chat_if_needed(
                    workspace_id=workspace_id,
                    team_id=team_id,
                    issue_number=number,
                    activity_type=activity["type"],
                    pr=pr,
                    actor_login=actor,
                    task_state=patch.get("state"),
                )
                updated += 1
        return updated

    def _apply_review(
        self,
        *,
        review: dict[str, Any],
        pr: dict[str, Any],
        repo_full_name: str,
        repo_id: int | None = None,
    ) -> int:
        if (review.get("state") or "").lower() != "approved":
            return 0

        issue_numbers = issue_numbers_for_pr(pr)
        if not issue_numbers:
            return 0
        teams = self._store.find_teams_for_repo(repo_full_name, repo_id=repo_id)
        if not teams:
            return 0

        from github_webhook.domain.pr_sync import linked_pr_payload

        linked = linked_pr_payload(pr)
        actor = (review.get("user") or {}).get("login") or "github"
        activity = {
            "type": "prApproved",
            "message": f"approved pull request #{linked['number']}",
            "actorLogin": actor,
            "actorUid": None,
            "metadata": {
                "prNumber": linked["number"],
                "prUrl": linked.get("html_url"),
            },
            "createdAt": patch_timestamp(),
        }
        patch = {
            "linked_pr": linked,
            "updated_at": patch_timestamp(),
        }

        updated = 0
        for workspace_id, team_id in teams:
            for number in issue_numbers:
                issue_id = str(number)
                if not self._store.task_exists(workspace_id, team_id, issue_id):
                    continue
                if not task_accepts_pull_request_update(
                    self._store.get_task_state(workspace_id, team_id, issue_id)
                ):
                    continue
                self._store.patch_task(
                    workspace_id,
                    team_id,
                    issue_id,
                    patch,
                    workspace_id_field=workspace_id,
                    team_id_field=team_id,
                )
                self._store.append_activity(
                    workspace_id,
                    team_id,
                    issue_id,
                    activity,
                )
                self._post_pr_chat_if_needed(
                    workspace_id=workspace_id,
                    team_id=team_id,
                    issue_number=number,
                    activity_type="prApproved",
                    pr=pr,
                    actor_login=(review.get("user") or {}).get("login"),
                    task_state=self._store.get_task_state(
                        workspace_id, team_id, issue_id
                    ),
                )
                updated += 1
        return updated

    def _post_pr_chat_if_needed(
        self,
        *,
        workspace_id: str,
        team_id: str,
        issue_number: int,
        activity_type: str,
        pr: dict[str, Any],
        actor_login: str | None = None,
        task_state: str | None = None,
    ) -> None:
        chat = self._chat_store
        if chat is None or not should_post_pr_chat(activity_type):
            return
        issue_id = str(issue_number)
        title = self._store.get_task_title(workspace_id, team_id, issue_id)
        message = build_pull_request_chat_message(
            workspace_id=workspace_id,
            team_id=team_id,
            activity_type=activity_type,
            pr=pr,
            issue_number=issue_number,
            task_title=title,
            actor_login=actor_login,
            task_state=task_state,
        )
        chat.post_pull_request_message(
            workspace_id=workspace_id,
            team_id=team_id,
            message=message,
        )

    def _apply_issue(
        self,
        *,
        action: str,
        issue: dict[str, Any],
        repo_full_name: str,
        repo_id: int | None = None,
    ) -> int:
        if action not in ("closed", "reopened", "opened"):
            return 0
        number = issue_number_from_payload(issue)
        if number is None:
            return 0
        teams = self._store.find_teams_for_repo(repo_full_name, repo_id=repo_id)
        if not teams:
            return 0

        patch, activity = build_issue_task_patch(action=action, issue=issue)
        updated = 0
        issue_id = str(number)
        for workspace_id, team_id in teams:
            if not self._store.task_exists(workspace_id, team_id, issue_id):
                continue
            task_patch = dict(patch)
            # A manual completion already wrote Completed. Skip a redundant
            # rewrite when the GitHub issue-closed webhook echoes it back.
            if (
                action == "closed"
                and task_patch.get("state") in ("closed", "completed")
                and self._store.get_task_state(workspace_id, team_id, issue_id)
                == "completed"
            ):
                task_patch.pop("state", None)
            self._store.patch_task(
                workspace_id,
                team_id,
                issue_id,
                task_patch,
                workspace_id_field=workspace_id,
                team_id_field=team_id,
            )
            self._store.append_activity(
                workspace_id,
                team_id,
                issue_id,
                activity,
            )
            updated += 1
        return updated


def patch_timestamp() -> str:
    from datetime import datetime, timezone

    return datetime.now(timezone.utc).isoformat()