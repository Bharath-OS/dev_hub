"""In-memory TaskStore for unit tests."""

from __future__ import annotations

from typing import Any


class InMemoryTaskStore:
    def __init__(self) -> None:
        self.teams_by_repo: dict[str, list[tuple[str, str]]] = {}
        self.teams_by_repo_id: dict[int, list[tuple[str, str]]] = {}
        self.tasks: dict[str, dict[str, Any]] = {}
        self._activities: dict[str, list[dict[str, Any]]] = {}

    def _key(self, workspace_id: str, team_id: str, issue_number: str) -> str:
        return f"{workspace_id}|{team_id}|{issue_number}"

    def seed_team(
        self,
        workspace_id: str,
        team_id: str,
        repo_full_name: str,
        *,
        repo_id: int | None = None,
    ) -> None:
        self.teams_by_repo.setdefault(repo_full_name, []).append(
            (workspace_id, team_id)
        )
        if repo_id is not None:
            self.teams_by_repo_id.setdefault(repo_id, []).append(
                (workspace_id, team_id)
            )

    def seed_task(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
        data: dict[str, Any],
    ) -> None:
        self.tasks[self._key(workspace_id, team_id, issue_number)] = dict(data)

    def get_task(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
    ) -> dict[str, Any]:
        return self.tasks[self._key(workspace_id, team_id, issue_number)]

    def activities(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
    ) -> list[dict[str, Any]]:
        return list(self._activities.get(self._key(workspace_id, team_id, issue_number), []))

    def find_teams_for_repo(
        self,
        repo_full_name: str,
        *,
        repo_id: int | None = None,
    ) -> list[tuple[str, str]]:
        seen: set[tuple[str, str]] = set()
        out: list[tuple[str, str]] = []
        for pair in self.teams_by_repo.get(repo_full_name, []):
            if pair not in seen:
                seen.add(pair)
                out.append(pair)
        if repo_id is not None:
            for pair in self.teams_by_repo_id.get(repo_id, []):
                if pair not in seen:
                    seen.add(pair)
                    out.append(pair)
        return out

    def task_exists(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
    ) -> bool:
        return self._key(workspace_id, team_id, issue_number) in self.tasks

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
        key = self._key(workspace_id, team_id, issue_number)
        current = self.tasks.get(key, {})
        current.update(patch)
        current["workspace_id"] = workspace_id_field
        current["team_id"] = team_id_field
        self.tasks[key] = current

    def append_activity(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
        activity: dict[str, Any],
    ) -> None:
        key = self._key(workspace_id, team_id, issue_number)
        self._activities.setdefault(key, []).append(activity)

    def get_task_state(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
    ) -> str | None:
        task = self.tasks.get(self._key(workspace_id, team_id, issue_number))
        if not task:
            return None
        state = task.get("state")
        return None if state is None else str(state)

    def get_task_title(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
    ) -> str | None:
        key = self._key(workspace_id, team_id, issue_number)
        task = self.tasks.get(key)
        if not task:
            return None
        title = str(task.get("title") or "").strip()
        return title or None