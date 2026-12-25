# Remaining features

Analysis date: 26 December 2026  
Base: `development` at the PR #32 merge, plus the task lifecycle work on PR #34

This report lists product work that is still missing or only partly built. README claims are treated as aspirations, not proof.

## Product scope

Direct messages and Google Maps are out of the product. Do not implement them.

Tasks no longer require a GitHub issue. Create Task asks whether to open one. Unchecked tasks stay in Firestore and are ignored by GitHub webhooks.

## Core product still incomplete

| Feature | Status | Notes |
| :--- | :--- | :--- |
| Kanban board | Missing | Tasks are list-based. A board should use Created, Started, In Progress, Completed, and Closed. |
| Calls tab | Placeholder | Bottom nav Calls screen only says to start calls from team chat. Call history lives in the team chat menu. |
| In-app PR approve | Missing | Task detail can open GitHub. Team leads cannot approve a PR inside DevHub. |
| Chat reactions, threads, replies | Missing | Messages are send/receive plus media, task cards, and PR cards. |
| Payments / Razorpay | Missing | Profile shows a Free plan label. There is no subscription flow. |
| Stakeholder web portal in this repo | External | Invite emails point at `https://devhub-stakeholders.web.app`. The portal source is not in this Flutter repo. |
| Link an already-installed GitHub App | Missing | Workspace status is read only from `Workspaces/{id}.githubAppInstallation`. Installing the app on GitHub without the in-app Connect flow does not write that field. |
| GitHub App reconnect after a manual install | Missing | Refresh only works after an `installationId` is already stored on the workspace. |
| Workspace favorites / recent | Removed | Filter chips for Recent and Favorites were not backed by data and were removed from the list UI. |
| Firestore-only teams | Not started | Team creation still creates a GitHub organization team. Duplicate names such as Frontend fail on GitHub. |
| Repository collaborator grant | Missing | `AddRepoCollaboratorUseCase` throws `UnimplementedError`. |
| Full visual redesign | Not started | Contrast and a few screen inconsistencies were fixed. A recruiter-facing redesign is still open. |
| Task detail timeline | Missing | Activity and chat already record status, PR, and merge events. The detail screen does not show that lifecycle as a timeline. |

## Partly built features

| Feature | What works | What is still thin |
| :--- | :--- | :--- |
| Task lifecycle | Manual Created / Started / In Progress / Completed, optional GitHub issue, webhook In Progress on PR open and Closed on merge | Lives on PR #34 until merge. Webhook function must be redeployed after merge. Older documents still store `open` and `in_review`; the app maps those to Created and In Progress. |
| Team chat | Realtime text, images, documents, voice notes, mute, search | Search only covers messages already loaded in the current chat session. |
| Voice / video calls | 1:1, selected members, entire team; ringing, accept, history | Needs Agora App ID on the client and Agora App ID + certificate on Cloud Functions. Group video layout is still a single remote pane. |
| Stakeholder invites | Admin invite, pending/accepted/rejected lists, reinvite | Portal UX is outside this repo. Any change to the Stakeholders collection or invite fields must be reported to the portal owner. |
| Notifications | Chat push, mute per team, tap routing | No in-app notification inbox. |
| Workspace hub | Overview, teams, tasks, activity, announcements | Some metrics and quick actions are still lighter than a production dashboard. Progress gives half credit to Started and In Progress. |
| Membership | Invites, roles, team leads | Membership still depends on GitHub org/team APIs and a high-privilege user token. |

## Out of scope

- Direct messages
- Google Maps location sharing
- Razorpay subscriptions, until the core demo path is reliable

## Suggested completion order

1. Merge PR #34 after CI passes, then redeploy the GitHub webhook function.
2. Make GitHub App connect, webhook sync, and developer workspace access reliable after deploy.
3. Replace the empty Calls tab with call history.
4. Store teams in Firestore only, and add repository collaborator access as a separate invite step.
5. Reduce GitHub token privilege and move issue writes to the GitHub App.
6. Add Kanban on the current task statuses.
7. Then consider reactions or AI helpers.
