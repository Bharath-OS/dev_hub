"""GitHub App JWT and installation access tokens."""

from __future__ import annotations

import os
import time
from typing import Any

import jwt
import requests

_GITHUB_API = "https://api.github.com"


def _app_id() -> str:
    app_id = (os.environ.get("GITHUB_APP_ID") or "").strip()
    if not app_id:
        raise ValueError("GITHUB_APP_ID is not configured")
    return app_id


def _private_key_pem() -> str:
    key = (os.environ.get("GITHUB_APP_PRIVATE_KEY") or "").strip()
    if not key:
        raise ValueError("GITHUB_APP_PRIVATE_KEY is not configured")
    return key.replace("\\n", "\n")


def create_app_jwt(*, ttl_seconds: int = 540) -> str:
    now = int(time.time())
    payload = {
        "iat": now - 60,
        "exp": now + ttl_seconds,
        "iss": _app_id(),
    }
    return jwt.encode(payload, _private_key_pem(), algorithm="RS256")


def _auth_headers(token: str) -> dict[str, str]:
    return {
        "Authorization": f"Bearer {token}",
        "Accept": "application/vnd.github+json",
        "X-GitHub-Api-Version": "2022-11-28",
    }


def get_installation(installation_id: int) -> dict[str, Any]:
    app_jwt = create_app_jwt()
    url = f"{_GITHUB_API}/app/installations/{installation_id}"
    resp = requests.get(url, headers=_auth_headers(app_jwt), timeout=30)
    resp.raise_for_status()
    return resp.json()


def _get_account_installation(path: str) -> dict[str, Any] | None:
    """Return installation JSON, or None when GitHub reports 404."""
    app_jwt = create_app_jwt()
    url = f"{_GITHUB_API}{path}"
    resp = requests.get(url, headers=_auth_headers(app_jwt), timeout=30)
    if resp.status_code == 404:
        return None
    resp.raise_for_status()
    data = resp.json()
    return data if isinstance(data, dict) else None


def get_org_installation(org: str) -> dict[str, Any] | None:
    from urllib.parse import quote

    login = (org or "").strip()
    if not login:
        return None
    return _get_account_installation(f"/orgs/{quote(login, safe='')}/installation")


def get_user_installation(username: str) -> dict[str, Any] | None:
    from urllib.parse import quote

    login = (username or "").strip()
    if not login:
        return None
    return _get_account_installation(f"/users/{quote(login, safe='')}/installation")


def put_repo_collaborator(
    owner: str,
    repo: str,
    username: str,
    permission: str,
    token: str,
) -> Any:
    from urllib.parse import quote

    url = (
        f"{_GITHUB_API}/repos/{quote(owner, safe='')}/"
        f"{quote(repo, safe='')}/collaborators/{quote(username, safe='')}"
    )
    return requests.put(
        url,
        headers=_auth_headers(token),
        json={"permission": permission},
        timeout=30,
    )


def get_installation_access_token(installation_id: int) -> str:
    app_jwt = create_app_jwt()
    url = f"{_GITHUB_API}/app/installations/{installation_id}/access_tokens"
    resp = requests.post(url, headers=_auth_headers(app_jwt), timeout=30)
    resp.raise_for_status()
    data = resp.json()
    token = str(data.get("token") or "").strip()
    if not token:
        raise ValueError("GitHub returned an empty installation token")
    return token


def list_installation_repositories(installation_id: int) -> list[dict[str, Any]]:
    """Paginate /installation/repositories for the installation token."""
    token = get_installation_access_token(installation_id)
    repos: list[dict[str, Any]] = []
    page = 1
    while True:
        url = f"{_GITHUB_API}/installation/repositories"
        resp = requests.get(
            url,
            headers=_auth_headers(token),
            params={"per_page": 100, "page": page},
            timeout=30,
        )
        resp.raise_for_status()
        data = resp.json()
        batch = data.get("repositories") or []
        if not isinstance(batch, list):
            break
        repos.extend(batch)
        total = int(data.get("total_count") or 0)
        if len(repos) >= total or not batch:
            break
        page += 1
    return repos


def create_issue(
    owner: str,
    repo: str,
    body: dict[str, Any],
    token: str,
) -> Any:
    from urllib.parse import quote

    url = (
        f"{_GITHUB_API}/repos/{quote(owner, safe='')}/"
        f"{quote(repo, safe='')}/issues"
    )
    return requests.post(
        url,
        headers=_auth_headers(token),
        json=body,
        timeout=30,
    )


def update_issue(
    owner: str,
    repo: str,
    number: int,
    body: dict[str, Any],
    token: str,
) -> Any:
    from urllib.parse import quote

    url = (
        f"{_GITHUB_API}/repos/{quote(owner, safe='')}/"
        f"{quote(repo, safe='')}/issues/{int(number)}"
    )
    return requests.patch(
        url,
        headers=_auth_headers(token),
        json=body,
        timeout=30,
    )


def fetch_pull(
    owner: str,
    repo: str,
    number: int,
    token: str,
) -> Any:
    from urllib.parse import quote

    url = (
        f"{_GITHUB_API}/repos/{quote(owner, safe='')}/"
        f"{quote(repo, safe='')}/pulls/{int(number)}"
    )
    return requests.get(url, headers=_auth_headers(token), timeout=30)


def fetch_issue(owner: str, repo: str, number: int, *, token: str) -> dict[str, Any]:
    url = f"{_GITHUB_API}/repos/{owner}/{repo}/issues/{number}"
    resp = requests.get(url, headers=_auth_headers(token), timeout=30)
    resp.raise_for_status()
    return resp.json()


def list_pulls_for_issue(
    owner: str,
    repo: str,
    issue_number: int,
    *,
    token: str,
) -> list[dict[str, Any]]:
    url = f"{_GITHUB_API}/repos/{owner}/{repo}/issues/{issue_number}/timeline"
    resp = requests.get(
        url,
        headers={
            **_auth_headers(token),
            "Accept": "application/vnd.github.mockingbird-preview+json",
        },
        timeout=30,
    )
    if resp.status_code == 404:
        return []
    resp.raise_for_status()
    events = resp.json()
    if not isinstance(events, list):
        return []
    prs: list[dict[str, Any]] = []
    for ev in events:
        if ev.get("event") == "cross-referenced" and ev.get("source", {}).get("issue"):
            src = ev["source"]["issue"]
            if src.get("pull_request"):
                prs.append(src)
    return prs