# Feature enhancements

Analysis date: 23 December 2026

Goal: make DevHub easier to use, safer to publish, less dependent on a high-privilege GitHub user token, and strong enough for a second portfolio project without turning it into a crowded super-app.

## Reduce GitHub dependency

Yes. Keep GitHub where it is the source of truth, and stop using the signed-in user's token as a master key.

### Keep on GitHub

- Create a GitHub Issue only when the task asks for one
- Track a linked pull request as In Progress, and a merge as Closed
- Grant repository collaborator access when a member needs the repo
- Webhooks through the GitHub App, not through each user's token

### Move off the user token

Today every login asks for `user`, `read:org`, `repo`, and `admin:org`. That is the main publishing and security problem.

Recommended split:

1. **Login scopes:** `user` and `read:org` only. Enough to identify the person and list orgs.
2. **GitHub App installation token:** create issues, comment, close/reopen, read PRs, manage team membership for the linked repo.
3. **DevHub membership as the access source:** workspace members live in Firestore. GitHub team sync becomes optional, not a gate for chat, calls, or viewing tasks.
4. **Do not store long-lived user tokens** with admin org rights on device if the App can perform the write.

### Product effect

A developer can be invited by email or GitHub username, join the workspace, chat, take tasks, and join calls even if they cannot administer the org. Stakeholders never need GitHub at all.

Installing the GitHub App is still required for live issue/PR sync. The app should say that clearly, and Connect must remain the path that links the installation to the workspace.

## App-side features that stay small and useful

These raise the demo without overwhelming the current navigation.

1. **Calls tab as history.** Replace the placeholder with recent team calls and a shortcut back to the team chat.
2. **Kanban using existing statuses.** Columns for Created, Started, In Progress, and a finished column for Completed and Closed. Do not add PR-opened or merged columns.
3. **Task detail timeline.** Show the real lifecycle: Created, then Started or In Progress, then Completed for manual work. A linked pull request moves the task to In Progress, and a merge moves it to Closed. Do not add PR-opened or merged as task statuses.
4. **Workspace setup checklist.** Invite members, connect GitHub App, create first milestone, create first task. Reduces first-run friction.
5. **Notification inbox.** A simple list of task, PR, chat, and call events. Push already exists.
6. **Empty and error states with the next action.** Example: permission denied should say whether rules, membership, or the signed-in GitHub account is the problem.

Skip for now: payments, reactions, and a second task system beside GitHub Issues. Direct messages and Maps are out of the product.

## Stakeholder portal

Stakeholders should not install a GitHub App or hold a GitHub token.

Useful portal features:

- Accept / reject invite
- Workspace progress and milestone dates
- Read-only task board with status, without GitHub links unless the repo is public
- Announcements from the workspace hub
- Comment on a task or milestone for the team
- Weekly summary email

Keep the portal read-mostly. Editing issues from the portal would recreate GitHub permission problems.

## UI / UX redesign direction

The current UI is usable but uneven: mixed hardcoded colors, placeholder tabs, and GitHub setup that looks broken after a manual install.

A recruiter-facing redesign should:

- Use one theme-aware color system on every screen
- Make the workspace hub the home: progress, my tasks, unread chat, GitHub App status
- Keep four tabs: Workspaces, Tasks, Calls, Profile
- Put GitHub connection in setup, not as a surprise banner after the user already installed the app
- Prefer one primary action per screen
- Show profile photos wherever a person is named

Do this as a dedicated design pass after the current bug fixes, not as scattered restyles.

## Security improvements

- Stop requesting `admin:org` and `repo` at login
- Never log GitHub tokens
- Keep Agora certificate and GitHub App private key only in function secrets
- Deploy Firestore rules with every membership change
- Treat stakeholder invite tokens as secrets; expire unused invites
- Limit call start to admin / team lead, which the backend already does

## AI features worth adding later

Keep AI optional and tied to existing objects.

| Feature | Why it helps | Keep it small |
| :--- | :--- | :--- |
| Draft a task from a chat message | Turns discussion into a GitHub Issue with title, assignee, and milestone | User confirms before create |
| PR summary on the task | Reviewers see what changed without opening GitHub first | 4–6 lines, link to the PR |
| Daily standup digest | Workspace hub card: completed, in progress, blocked | Generated from tasks and PRs already in Firestore |
| Stakeholder weekly update | Portal + email in plain language | Admin reviews before send |
| Search across loaded workspace activity | “What is blocking Milestone 1?” | Read-only answers with links |

Do not add a general chatbot as the home screen. Recruiters will remember a clean task-to-PR loop more than a pile of AI buttons.

## What would make the project impressive

A strong demo path:

1. Admin creates a workspace and connects the GitHub App from DevHub.
2. Admin invites a developer and a stakeholder.
3. Team lead creates a task and chooses whether it needs a GitHub Issue.
4. Developer opens a PR; chat records the PR, and the linked task moves to In Progress.
5. PR merge moves the task to Closed. A manual task is marked Completed in the app.
6. Stakeholder sees progress in the portal without GitHub.
7. Team lead starts a video call from chat; both sides see camera and photos.

That story needs reliability more than extra modules.
