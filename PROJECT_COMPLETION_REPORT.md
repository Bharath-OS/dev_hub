# DevHub project completion report

**Analysis date:** 23 December 2026  
**Supersedes:** the 14 November 2026 completion report, which described webhooks, My Tasks, and the stakeholder flow as missing.

This file is the index. Detailed findings live in:

- [Remaining features](docs/analysis/remaining-features.md)
- [Issues, edge cases, and unused UI](docs/analysis/issues-edge-cases-unused-ui.md)
- [Feature enhancements](docs/analysis/feature-enhancements.md)

## Current product shape

DevHub is a Flutter + Firebase workspace app with GitHub login, teams, membership, milestones, GitHub-backed tasks, team chat, announcements, stakeholder invites, GitHub App webhooks, and Agora calls.

The November report understated later work. Webhooks, My Tasks, task status workflow, PR chat cards, stakeholder invites, and calls now exist in the repo. README items such as Kanban, DMs, Maps, and Razorpay are still unbuilt.

## What still blocks a production demo

1. GitHub App status is stored on the workspace only after the in-app Connect flow. A GitHub-side install alone leaves the “not connected” banner.
2. Developer workspace lists fail with permission-denied until Firestore rules are deployed and `memberUids` contains the caller’s GitHub ID string.
3. Calls need Agora credentials on Cloud Functions, not only a client `--dart-define`.
4. Login still requests high-privilege GitHub scopes (`repo`, `admin:org`).
5. Calls tab, Kanban, and the stakeholder portal experience are unfinished or live outside this repo.

## Fixes landed with this analysis

- Stakeholders list accepts `invitedBy` as a map or string, and invites write the map required by rules.
- Call screens use one Agora engine, hide the ringing timer, and show profile photos when available.
- GitHub App card explains that Connect is required to link the workspace.
- Chat search, team-info call/search actions, and workspace All/Owned/Joined filters are wired.
- GitHub token logging removed; fake Premium plan removed.

## Recommended next work

Follow the order in the remaining-features report: reliability and GitHub App linking first, then calls/Kanban, then GitHub privilege reduction, then optional AI helpers.
