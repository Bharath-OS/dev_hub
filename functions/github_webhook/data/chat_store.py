"""Team chat persistence port."""

from __future__ import annotations

from typing import Any, Protocol


class ChatStore(Protocol):
    def post_pull_request_message(
        self,
        *,
        workspace_id: str,
        team_id: str,
        message: dict[str, Any],
    ) -> None:
        ...