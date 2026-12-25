# DevHub project completion report

**Analysis date:** 26 December 2026  
**Supersedes:** the 23 December 2026 report, and the 14 November 2026 report before that.

This file is the index. Detailed findings live in:

- [Remaining features](docs/analysis/remaining-features.md)
- [Issues, edge cases, and unused UI](docs/analysis/issues-edge-cases-unused-ui.md)
- [Feature enhancements](docs/analysis/feature-enhancements.md)

Read this index first. Open only the report that matches the current task.

## Current product shape

DevHub is a Flutter + Firebase workspace app with GitHub login, teams, membership, milestones, tasks, team chat, announcements, stakeholder invites, GitHub App webhooks, and Agora calls.

Tasks are workspace records. A GitHub issue is optional. Manual work moves **Created → Started or In Progress → Completed**. A linked pull request moves the task to **In Progress**, and a merge moves it to **Closed**. Pull request opened and merged are activity events, not task statuses.

Direct messages and Maps are out of the product. They were advertised in older README copy and were never built. Kanban and Razorpay are still unbuilt. The stakeholder web portal lives in a separate repo.

`development` already contains the contrast, workspace-list, stakeholder-list, call-preview, and GitHub App banner fixes from PRs #31 and #32. The task lifecycle change is on PR #34 and is not on `development` until that PR merges.

## What still blocks a production demo

1. GitHub App status is stored on the workspace only after the in-app Connect flow. A GitHub-side install alone leaves the workspace unlinked.
2. Developer workspace lists fail with permission-denied until Firestore rules are deployed and `memberUids` contains the caller’s GitHub ID string.
3. Calls need Agora credentials on Cloud Functions, not only a client `--dart-define`.
4. Login still requests high-privilege GitHub scopes (`repo`, `admin:org`).
5. Teams are still created as GitHub organization teams, so two workspaces cannot both use a name such as Frontend.
6. The Calls tab is still a placeholder. The stakeholder portal is outside this repo and must be told about any Stakeholders or task-document contract change.
7. After PR #34 merges, the GitHub webhook function must be redeployed or pull request events will keep writing the old `in_review` state.

## Fixes already on development

- Stakeholders list accepts `invitedBy` as a map or string, and invites write the map required by rules.
- Call screens use one Agora engine, hide the ringing timer, and show profile photos when available.
- GitHub App card explains that Connect is required to link the workspace.
- Chat search, team-info call/search actions, and workspace All/Owned/Joined filters are wired.
- GitHub token logging removed. Fake Premium plan replaced with a Free plan label.
- Workspace contrast, list retry, and pull-to-refresh.

## In progress on PR #34

- Manual and GitHub task lifecycles use separate statuses.
- Create Task asks whether to open a GitHub issue.
- Direct messages and Maps are removed from the advertised feature list.

## Recommended next work

1. Land PR #34 after CI passes, then redeploy the GitHub webhook function.
2. Make GitHub App connect, webhook sync, and developer workspace access reliable after deploy.
3. Replace the empty Calls tab with call history.
4. Move DevHub teams to Firestore only, and grant repository collaborator access separately.
5. Reduce GitHub login scopes and move issue writes to the GitHub App.
6. Add Kanban on the current statuses: Created, Started, In Progress, Completed, Closed.
7. Leave payments, reactions, and AI helpers until the demo path above is reliable.

Do not rebuild direct messages or Maps. Do not change `Workspaces/{id}/Stakeholders` without telling the owner, because the portal reads that collection.
