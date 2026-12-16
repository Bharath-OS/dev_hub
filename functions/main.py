"""Cloud Functions entry point for DevHub (notifications + GitHub webhook)."""

from __future__ import annotations

from firebase_admin import initialize_app
from firebase_functions import https_fn, options

initialize_app()

# Firestore notification triggers (must import after initialize_app).
from notifications import (  # noqa: E402,F401
    on_member_team_added,
    on_task_completed,
    on_task_created,
    on_team_chat_message_created,
    on_team_call_ringing,
    on_workspace_invitation_created,
)

from agora_rtc_token import agora_rtc_token  # noqa: E402,F401
from start_team_call import start_team_call  # noqa: E402,F401
from github_webhook.http.handler import handle_github_webhook_request  # noqa: E402


@https_fn.on_request(
    cors=options.CorsOptions(cors_origins="*", cors_methods=["post", "get"]),
    memory=options.MemoryOption.MB_256,
    secrets=["GITHUB_WEBHOOK_SECRET"],
)
def github_webhook(req: https_fn.Request) -> https_fn.Response:
    """Canonical exported HTTP function for GitHub repo webhooks.

    Older docs may reference ``handle_github_webhook`` as a logical handler
    name; production should call this ``github_webhook`` endpoint only.
    """
    return handle_github_webhook_request(req)