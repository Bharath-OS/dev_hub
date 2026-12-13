"""Firestore chat messages under Workspaces/.../Teams/.../Messages."""

from __future__ import annotations

from typing import Any

from firebase_admin import firestore


class FirestoreChatStore:
    def __init__(self, db: Any) -> None:
        self._db = db

    def post_pull_request_message(
        self,
        *,
        workspace_id: str,
        team_id: str,
        message: dict[str, Any],
    ) -> None:
        col = (
            self._db.collection("Workspaces")
            .document(workspace_id)
            .collection("Teams")
            .document(team_id)
            .collection("Messages")
        )
        doc_id = col.document().id
        payload = {
            **message,
            "id": doc_id,
            "createdAt": firestore.SERVER_TIMESTAMP,
        }
        col.document(doc_id).set(payload)