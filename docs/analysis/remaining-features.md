# Remaining features

Analysis date: 23 December 2026  
Branch reviewed: `cursor/project-audit-fixes-99b2` (includes the contrast / workspace-list work from PR #31)

This report lists product work that is still missing or only partly built. README claims are treated as aspirations, not proof.

## Core product still incomplete

| Feature | Status | Notes |
| :--- | :--- | :--- |
| Kanban board | Missing | Tasks are list-based. There is no To Do / In Progress / In Review / Done board. |
| Direct messages | Missing | Chat is team rooms only. README still advertises 1:1 DMs. |
| Calls tab | Placeholder | Bottom nav Calls screen only says to start calls from team chat. Call history lives in the team chat menu. |
| In-app PR approve | Missing | Task detail can open GitHub. Team leads cannot approve a PR inside DevHub. |
| Chat reactions, threads, replies | Missing | Messages are send/receive plus media, task cards, and PR cards. |
| Location pins | Missing | README feature; no Maps integration. |
| Payments / Razorpay | Missing | Profile previously showed a fake Premium plan. That fake UI was replaced with a Free plan label. |
| Stakeholder web portal in this repo | External | Invite emails point at `https://devhub-stakeholders.web.app`. The portal source is not in this Flutter repo. |
| Link an already-installed GitHub App | Missing | Workspace status is read only from `Workspaces/{id}.githubAppInstallation`. Installing the app on GitHub without the in-app Connect flow does not write that field. |
| GitHub App reconnect after a manual install | Missing | Refresh only works after an `installationId` is already stored on the workspace. |
| Workspace favorites / recent | Missing | Filter chips for Recent and Favorites were not backed by data. They were removed from the list UI. |
| Full visual redesign | Not started | Contrast and a few screen inconsistencies were fixed. A recruiter-facing redesign is still open. |

## Partly built features

| Feature | What works | What is still thin |
| :--- | :--- | :--- |
| GitHub issue / task lifecycle | Create, assign, status workflow, My Tasks, webhook-driven PR cards | No Kanban. Status still depends on GitHub App install + webhooks. |
| Team chat | Realtime text, images, documents, voice notes, mute, search | Search only covers messages already loaded in the current chat session. |
| Voice / video calls | 1:1, selected members, entire team; ringing, accept, history | Needs Agora App ID on the client **and** Agora App ID + certificate on Cloud Functions. Group video layout is still a single remote pane. |
| Stakeholder invites | Admin invite, pending/accepted/rejected lists, reinvite | List crashed when `invitedBy` was a map. Parsing now accepts map or string. Portal UX is outside this repo. |
| Notifications | Chat push, mute per team, tap routing | No in-app notification inbox. |
| Workspace hub | Overview, teams, tasks, activity, announcements | Some README metrics and quick actions are still lighter than a production dashboard. |
| Membership | Invites, roles, team leads, GitHub team sync | Adding a repo collaborator is an unimplemented use case. Membership still depends on GitHub org/team APIs and a high-privilege user token. |

## README items that should stay deferred

These add surface area without helping a recruiter demo of the current product:

- Razorpay subscriptions
- Google Maps location sharing
- Direct messages, until team chat search, mute, and media feel finished

## Suggested completion order

1. Make GitHub App connect, webhook sync, and developer workspace access reliable after deploy.
2. Finish call setup (function secrets, camera preview, avatars) and replace the empty Calls tab with call history.
3. Add a simple Kanban view on top of the existing task statuses.
4. Reduce GitHub token privilege and move repo writes to the GitHub App.
5. Then consider DMs, reactions, or AI helpers.
