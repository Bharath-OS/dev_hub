"""Cloud Functions entry point for DevHub (notifications + GitHub webhook)."""

from __future__ import annotations

from firebase_admin import initialize_app
from firebase_functions import https_fn, options

initialize_app()

# Firestore notification triggers (must import after initialize_app).
from notifications import (  # noqa: E402,F401
    on_announcement_created,
    on_member_team_added,
    on_milestone_completed,
    on_task_assignees_changed,
    on_task_completed,
    on_task_created,
    on_task_issue_reopened,
    on_task_reopened,
    on_team_chat_message_created,
    on_team_call_ringing,
    on_workspace_invitation_created,
)

from stakeholder_invites import (  # noqa: E402,F401
    on_stakeholder_invite_created,
    on_stakeholder_invite_updated,
)

from stakeholder_profiles import list_stakeholder_profiles  # noqa: E402,F401

from agora_rtc_token import agora_rtc_token  # noqa: E402,F401
from start_team_call import start_team_call  # noqa: E402,F401
from github_webhook.http.handler import handle_github_webhook_request  # noqa: E402
from github_app.setup_callback import handle_setup_callback  # noqa: E402
from github_app.callables import (  # noqa: E402,F401
    prepare_github_app_install,
    refresh_github_app_installation,
    sync_team_github,
    add_repo_collaborator,
    create_github_issue,
    update_github_issue,
    read_github_pull,
    list_org_app_repositories,
)

from subscriptions.razorpay_subscription import (  # noqa: E402,F401
    cancel_razorpay_subscription,
    create_razorpay_subscription,
    list_razorpay_invoices,
    list_subscription_plans,
    razorpay_webhook,
    refresh_razorpay_subscription,
    verify_razorpay_subscription,
)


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


@https_fn.on_request(
    cors=options.CorsOptions(cors_origins="*", cors_methods=["get"]),
    memory=options.MemoryOption.MB_256,
    secrets=[
        "GITHUB_WEBHOOK_SECRET",
        "GITHUB_APP_ID",
        "GITHUB_APP_PRIVATE_KEY",
    ],
)
def github_app_setup_callback(req: https_fn.Request) -> https_fn.Response:
    """GitHub App Setup URL callback — records installation on the workspace."""
    return handle_setup_callback(req)