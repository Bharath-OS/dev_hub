"""Firestore implementation of [TaskStore]."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any


class FirestoreTaskStore:
    def __init__(self, db: Any) -> None:
        self._db = db

    def find_teams_for_repo(self, repo_full_name: str) -> list[tuple[str, str]]:
        full_name = (repo_full_name or "").strip()
        if not full_name:
            return []

        results: list[tuple[str, str]] = []
        try:
            snaps = (
                self._db.collection_group("Teams")
                .where("linked repo full name", "==", full_name)
                .stream()
            )
            for doc in snaps:
                parent = doc.reference.parent.parent
                if parent is None:
                    continue
                results.append((parent.id, doc.id))
        except Exception:
            for ws in self._db.collection("Workspaces").stream():
                for team in ws.reference.collection("Teams").stream():
                    data = team.to_dict() or {}
                    if data.get("linked repo full name") == full_name:
                        results.append((ws.id, team.id))
        return results

    def _task_ref(self, workspace_id: str, team_id: str, issue_number: str) -> Any:
        return (
            self._db.collection("Workspaces")
            .document(workspace_id)
            .collection("Teams")
            .document(team_id)
            .collection("Tasks")
            .document(issue_number)
        )

    def task_exists(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
    ) -> bool:
        return self._task_ref(workspace_id, team_id, issue_number).get().exists

    def patch_task(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
        patch: dict[str, Any],
        *,
        workspace_id_field: str,
        team_id_field: str,
    ) -> None:
        payload = {
            **patch,
            "updated_at": patch.get("updated_at")
            or datetime.now(timezone.utc).isoformat(),
            "workspace_id": workspace_id_field,
            "team_id": team_id_field,
        }
        self._task_ref(workspace_id, team_id, issue_number).set(payload, merge=True)

    def append_activity(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
        activity: dict[str, Any],
    ) -> None:
        self._task_ref(workspace_id, team_id, issue_number).collection(
            "Activities"
        ).add(activity)

    def get_task_title(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
    ) -> str | None:
        snap = self._task_ref(workspace_id, team_id, issue_number).get()
        if not snap.exists:
            return None
        data = snap.to_dict() or {}
        title = (data.get("title") or "").strip()
        return title or None