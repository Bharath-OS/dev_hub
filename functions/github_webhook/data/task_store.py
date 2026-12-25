"""Task persistence port (Firestore-backed in production)."""

from __future__ import annotations

from typing import Any, Protocol


class TaskStore(Protocol):
    def find_teams_for_repo(
        self,
        repo_full_name: str,
        *,
        repo_id: int | None = None,
    ) -> list[tuple[str, str]]:
        """Return (workspace_id, team_id) pairs for teams linked to the repo."""

    def task_exists(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
    ) -> bool:
        ...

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
        ...

    def append_activity(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
        activity: dict[str, Any],
    ) -> None:
        ...

    def get_task_state(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
    ) -> str | None:
        ...

    def get_task_title(
        self,
        workspace_id: str,
        team_id: str,
        issue_number: str,
    ) -> str | None:
        ...