"""In-memory chat store for tests."""

from __future__ import annotations

from typing import Any


class InMemoryChatStore:
    def __init__(self) -> None:
        self.messages: list[dict[str, Any]] = []

    def post_pull_request_message(
        self,
        *,
        workspace_id: str,
        team_id: str,
        message: dict[str, Any],
    ) -> None:
        self.messages.append(
            {
                **message,
                "workspaceId": workspace_id,
                "teamId": team_id,
            }
        )