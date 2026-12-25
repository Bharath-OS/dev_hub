"""Firestore implementation of [TaskStore]."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any


class FirestoreTaskStore:
    def __init__(self, db: Any) -> None:
        self._db = db

    def find_teams_for_repo(
        self,
        repo_full_name: str,
        *,
        repo_id: int | None = None,
    ) -> list[tuple[str, str]]:
        full_name = (repo_full_name or "").strip()
        if not full_name and repo_id is None:
            return []

        results: list[tuple[str, str]] = []
        seen: set[tuple[str, str]] = set()

        def _append(ws_id: str, team_id: str) -> None:
            key = (ws_id, team_id)
            if key not in seen:
                seen.add(key)
                results.append(key)

        try:
            if full_name:
                snaps = (
                    self._db.collection_group("Teams")
                    .where("linked repo full name", "==", full_name)
                    .stream()
                )
                for doc in snaps:
                    parent = doc.reference.parent.parent
                    if parent is None:
                        continue
                    _append(parent.id, doc.id)
        except Exception:
            pass

        try:
            if repo_id is not None:
                snaps = (
                    self._db.collection_group("Teams")
                    .where("linked repo id", "==", repo_id)
                    .stream()
                )
                for doc in snaps:
                    parent = doc.reference.parent.parent
                    if parent is None:
                        continue
                    _append(parent.id, doc.id)
        except Exception:
            pass

        if not results:
            for ws in self._db.collection("Workspaces").stream():
                for team in ws.reference.collection("Teams").stream():
                    data = team.to_dict() or {}
                    match_name = full_name and data.get("linked repo full name") == full_name
                    raw_id = data.get("linked repo id")
                    match_id = False
                    if repo_id is not None and raw_id is not None:
                        try:
                            match_id = int(raw_id) == repo_id
                        except (TypeError, ValueError):
                            match_id = False
                    if match_name or match_id:
                        _append(ws.id, team.id)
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

    def get_task_state(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
    ) -> str | None:
        snap = self._task_ref(workspace_id, team_id, issue_number).get()
        if not snap.exists:
            return None
        data = snap.to_dict() or {}
        state = data.get("state")
        return None if state is None else str(state)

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