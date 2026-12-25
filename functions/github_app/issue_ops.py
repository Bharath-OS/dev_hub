"""Create, close, and read GitHub issues and pull requests with an installation token."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Callable

MISSING_APP = (
    "Connect the Dev Hub GitHub App for this workspace, then try again."
)
EXPIRED_APP = (
    "The GitHub App installation is missing or expired. "
    "Tap Refresh status on the workspace, then try again."
)
FORBIDDEN = (
    "The GitHub App does not have permission for this repository. "
    "Ask an admin to grant Issues and Pull requests access, then refresh."
)
LIST_MISSING_APP = (
    "Install the Dev Hub GitHub App on this organization, then refresh the repository list."
)


@dataclass(frozen=True)
class GitHubOpResult:
    ok: bool
    payload: Any
    error: str | None


def installation_id_of(workspace: dict[str, Any]) -> int | None:
    installation = workspace.get("githubAppInstallation") or {}
    if not isinstance(installation, dict):
        return None
    raw = installation.get("installationId")
    try:
        value = int(raw)
    except (TypeError, ValueError):
        return None
    return value if value > 0 else None


def _token_or_error(
    workspace: dict[str, Any],
    get_token: Callable[[int], str],
    *,
    missing: str = MISSING_APP,
) -> tuple[str | None, str | None]:
    installation_id = installation_id_of(workspace)
    if installation_id is None:
        return None, missing
    try:
        token = get_token(installation_id)
    except Exception:
        return None, EXPIRED_APP
    if not token:
        return None, EXPIRED_APP
    return token, None


def _map_status(status_code: int, *, not_found: str) -> str | None:
    if status_code in (200, 201):
        return None
    if status_code in (401,):
        return EXPIRED_APP
    if status_code == 403:
        return FORBIDDEN
    if status_code == 404:
        return not_found
    return "GitHub could not complete that request. Try again."


def create_issue(
    *,
    workspace: dict[str, Any],
    owner: str,
    repo: str,
    title: str,
    body: str,
    assignees: list[str],
    get_token: Callable[[int], str],
    post_issue: Callable[..., Any],
) -> GitHubOpResult:
    owner = (owner or "").strip()
    repo = (repo or "").strip().split("/")[-1]
    title = (title or "").strip()
    if not title:
        return GitHubOpResult(False, None, "Enter a task title.")
    if not owner or not repo:
        return GitHubOpResult(False, None, "Repository owner and name are required.")

    token, error = _token_or_error(workspace, get_token)
    if error:
        return GitHubOpResult(False, None, error)

    payload = {
        "title": title,
        "body": body or "",
        "assignees": [item for item in assignees if str(item).strip()],
    }
    try:
        response = post_issue(owner, repo, payload, token)
    except Exception:
        return GitHubOpResult(False, None, EXPIRED_APP)

    status_code = int(getattr(response, "status_code", 0) or 0)
    mapped = _map_status(
        status_code,
        not_found="GitHub could not find that repository.",
    )
    if mapped:
        return GitHubOpResult(False, None, mapped)
    data = response.json() if hasattr(response, "json") else {}
    return GitHubOpResult(True, data if isinstance(data, dict) else {}, None)


def update_issue(
    *,
    workspace: dict[str, Any],
    owner: str,
    repo: str,
    issue_number: str,
    title: str | None,
    body: str | None,
    assignees: list[str] | None,
    state: str | None,
    state_reason: str | None,
    get_token: Callable[[int], str],
    patch_issue: Callable[..., Any],
) -> GitHubOpResult:
    owner = (owner or "").strip()
    repo = (repo or "").strip().split("/")[-1]
    try:
        number = int(str(issue_number).strip())
    except (TypeError, ValueError):
        return GitHubOpResult(False, None, "A GitHub issue number is required.")
    if number <= 0 or not owner or not repo:
        return GitHubOpResult(False, None, "A GitHub issue number is required.")

    token, error = _token_or_error(workspace, get_token)
    if error:
        return GitHubOpResult(False, None, error)

    payload: dict[str, Any] = {}
    if title is not None:
        payload["title"] = title
    if body is not None:
        payload["body"] = body
    if assignees is not None:
        payload["assignees"] = assignees
    if state is not None:
        github_state = "closed" if state in ("closed", "completed") else "open"
        payload["state"] = github_state
    if state_reason:
        payload["state_reason"] = state_reason
    if not payload:
        return GitHubOpResult(False, None, "Nothing to update on the GitHub issue.")

    try:
        response = patch_issue(owner, repo, number, payload, token)
    except Exception:
        return GitHubOpResult(False, None, EXPIRED_APP)

    status_code = int(getattr(response, "status_code", 0) or 0)
    mapped = _map_status(
        status_code,
        not_found="GitHub could not find that issue.",
    )
    if mapped:
        return GitHubOpResult(False, None, mapped)
    data = response.json() if hasattr(response, "json") else {}
    return GitHubOpResult(True, data if isinstance(data, dict) else {}, None)


def read_pull_request(
    *,
    workspace: dict[str, Any],
    owner: str,
    repo: str,
    pull_number: int,
    get_token: Callable[[int], str],
    get_pull: Callable[..., Any],
) -> GitHubOpResult:
    owner = (owner or "").strip()
    repo = (repo or "").strip().split("/")[-1]
    try:
        number = int(pull_number)
    except (TypeError, ValueError):
        return GitHubOpResult(False, None, "A pull request number is required.")
    if number <= 0 or not owner or not repo:
        return GitHubOpResult(False, None, "A pull request number is required.")

    token, error = _token_or_error(workspace, get_token)
    if error:
        return GitHubOpResult(False, None, error)

    try:
        response = get_pull(owner, repo, number, token)
    except Exception:
        return GitHubOpResult(False, None, EXPIRED_APP)

    status_code = int(getattr(response, "status_code", 0) or 0)
    mapped = _map_status(
        status_code,
        not_found="GitHub could not find that pull request.",
    )
    if mapped:
        return GitHubOpResult(False, None, mapped)
    data = response.json() if hasattr(response, "json") else {}
    return GitHubOpResult(True, data if isinstance(data, dict) else {}, None)


def list_org_repositories(
    *,
    org: str,
    lookup_installation: Callable[[str], dict[str, Any] | None],
    get_token: Callable[[int], str],
    list_repos: Callable[[str], list[dict[str, Any]]],
) -> GitHubOpResult:
    org = (org or "").strip()
    if not org:
        return GitHubOpResult(False, None, "Choose an organization first.")
    try:
        installation = lookup_installation(org)
    except Exception:
        return GitHubOpResult(False, None, EXPIRED_APP)
    if not installation:
        return GitHubOpResult(False, None, LIST_MISSING_APP)
    try:
        installation_id = int(installation.get("id"))
    except (TypeError, ValueError):
        return GitHubOpResult(False, None, LIST_MISSING_APP)
    try:
        token = get_token(installation_id)
        repos = list_repos(token)
    except Exception:
        return GitHubOpResult(False, None, EXPIRED_APP)
    return GitHubOpResult(True, repos if isinstance(repos, list) else [], None)
