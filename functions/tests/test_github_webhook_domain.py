from __future__ import annotations

from conftest import load_fixture

from github_webhook.domain.issue_refs import parse_closing_issue_numbers
from github_webhook.domain.issue_sync import build_issue_task_patch
from github_webhook.domain.pr_sync import (
    build_pr_task_patch,
    task_accepts_pull_request_update,
)
from github_webhook.domain.signature import verify_github_signature

import hashlib
import hmac


def test_parse_closing_issue_numbers_from_pr_body():
    nums = parse_closing_issue_numbers(
        "Fix login",
        "This PR Fixes #42 and also closes #7",
    )
    assert nums == [42, 7]


def test_verify_signature_hmac_sha256():
    secret = "test-secret"
    body = b'{"hello":"world"}'
    digest = hmac.new(secret.encode(), body, hashlib.sha256).hexdigest()
    header = f"sha256={digest}"
    assert verify_github_signature(body, header, secret)


def test_verify_signature_rejects_invalid():
    assert not verify_github_signature(b"{}", "sha256=deadbeef", "secret")
    assert not verify_github_signature(b"{}", None, "secret")


def test_completed_task_rejects_pull_request_updates():
    assert task_accepts_pull_request_update("in_progress")
    assert task_accepts_pull_request_update("started")
    assert task_accepts_pull_request_update("open")
    assert not task_accepts_pull_request_update("completed")
    assert not task_accepts_pull_request_update("closed")


def test_pr_opened_sets_in_progress():
    payload = load_fixture("pr_opened.json")
    patch, activity = build_pr_task_patch(action="opened", pr=payload["pull_request"])
    assert patch["state"] == "in_progress"
    assert activity["type"] == "prOpened"
    assert patch["linked_pr"]["number"] == 99


def test_pr_merged_sets_completed():
    payload = load_fixture("pr_merged.json")
    patch, activity = build_pr_task_patch(
        action="closed",
        pr=payload["pull_request"],
    )
    assert patch["state"] == "completed"
    assert patch.get("closedViaPullRequest") is True
    assert activity["type"] == "prMerged"


def test_issue_reopened_clears_pull_request_close_flag():
    payload = load_fixture("issue_reopened.json")
    patch, _activity = build_issue_task_patch(
        action="reopened",
        issue=payload["issue"],
    )
    assert patch["closedViaPullRequest"] is False


def test_pr_closed_unmerged_sets_in_progress():
    payload = load_fixture("pr_closed_unmerged.json")
    patch, activity = build_pr_task_patch(
        action="closed",
        pr=payload["pull_request"],
    )
    assert patch["state"] == "in_progress"
    assert activity["type"] == "prClosed"


def test_issue_closed_sets_completed_state():
    payload = load_fixture("issue_closed.json")
    patch, activity = build_issue_task_patch(
        action="closed",
        issue=payload["issue"],
    )
    assert patch["state"] == "completed"
    assert activity["type"] == "statusChanged"


def test_issue_reopened_sets_open_state():
    payload = load_fixture("issue_reopened.json")
    patch, activity = build_issue_task_patch(
        action="reopened",
        issue=payload["issue"],
    )
    assert patch["state"] == "open"
    assert activity["type"] == "statusChanged"