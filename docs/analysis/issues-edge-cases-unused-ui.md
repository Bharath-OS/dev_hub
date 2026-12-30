# Issues, edge cases, and unused UI

Analysis date: 26 December 2026

This report covers bugs, edge cases, and screens or controls that look available but are unfinished. Items marked **fixed on development** landed in PRs #31 and #32. Items marked **fixed on PR #34** are in the open task-lifecycle pull request.

## Bugs found from device testing

### Stakeholders list crash

The Stakeholders screen showed:

`type 'Map<String, dynamic>' is not a subtype of type 'String?'`

Firestore rules require `invitedBy` to be a map with `firebaseUid`. The mobile client wrote a raw UID string and parsed `invitedBy` as a string.

**Fixed on development:** parse string or map; write the map shape; include the inviter display name. The portal must keep accepting `invitedBy` as a map. Older documents may still store a string.

### GitHub App banner after a GitHub-side install

Workspace info reads connection state only from `Workspaces/{id}.githubAppInstallation`. Installing the GitHub App from GitHub, without Connect in DevHub, never writes that field.

**Fixed on development:** banner copy says the workspace is not linked, and Connect starts the signed install URL. Refresh still cannot discover a manual install.

### Video call preview, avatar, and ringing timer

Outgoing and in-call screens created a second Agora engine. The ringing screen started a timer immediately. Call avatars never received a profile photo URL.

**Fixed on development:** video views use the session engine; ringing no longer shows a timer; avatars use profile photos when available. Deploy `start_team_call` for remote photos on new calls.

### Calls fail even with `--dart-define=AGORA_APP_ID`

Joining a channel needs a token from `agora_rtc_token`. That function requires `AGORA_APP_ID` and `AGORA_APP_CERTIFICATE` in the Cloud Functions environment.

If the callee never signed into DevHub, `start_team_call` returns `no_invitees_on_app`. Only workspace admins and team leads can start calls.

### Developer login: Firestore permission denied on Workspaces

Workspace list queries `memberUids` and `adminUids` with the caller's GitHub ID as a string.

Common remaining causes:

- Updated `firestore.rules` are not deployed to Firebase
- The developer was never added to the workspace `memberUids`
- `memberUids` stored a username or a numeric ID instead of the GitHub ID string
- The signed-in GitHub account is not the invited account

### Contrast and hardcoded light colors

Chat app bar, GitHub App card, and team info follow the active theme. A full pass over every remaining hardcoded color is still open.

### Task status no longer matches the old In Review flow

**Fixed on PR #34:** a pull request moves a linked task to In Progress, and a merge moves it to Closed. Manual completion writes `completed`. The issue-close webhook keeps `completed` if the app already wrote that state. Until the webhook function is redeployed, production can still write `in_review`. The app maps `in_review` to In Progress.

## Other code issues

| Issue | Why it matters |
| :--- | :--- |
| GitHub OAuth requests `repo` and `admin:org` for every login | Highest-privilege user tokens are hard to publish and risky if leaked. |
| GitHub access token was printed with `debugPrint` | **Fixed on development.** Tokens must never be logged. |
| `adminUids` parsed with `cast<String>()` | **Fixed on development** by mapping with `toString()`. |
| Stakeholder invite wrote `invitedBy` as a string | **Fixed on development.** |
| `refresh_github_app_installation` returns early with no `installationId` | Users who installed on GitHub first get no recovery path except Connect. |
| Call token errors | In-call surfaces the function message, including missing Agora configuration. |
| Workspace list depends on deployed rules | Local app builds can still hit permission-denied against old production rules. |
| README Firestore rules are outdated | README still shows lowercase `workspaces/{id}/members/{auth.uid}` rules that do not match the live schema. |
| Profile name overwrite on re-login | Still worth a dedicated auth regression check. |
| GitHub team names are unique per organization | Two workspaces cannot both create a team named Frontend. Teams should live in Firestore only. |
| Task create required a linked repository | **Fixed on PR #34.** A task can be created without a GitHub issue. |

## Edge cases still unhandled

- Developer is invited in GitHub but `memberUids` repair fails, so the workspace never appears.
- Workspace `memberUids` contains mixed types; list queries use a string GitHub ID.
- GitHub App installed on the org, but the workspace repository was not granted.
- GitHub App setup callback expires or is opened without `state`.
- Stakeholder invite email send fails after the Firestore doc is created.
- Call invitee has a GitHub membership but no Firebase user yet.
- Group call: one invitee accepts, others decline; UI still uses a single remote video pane.
- Call accepted on another device while the ringing screen is open.
- Chat search cannot find older messages that were never loaded.
- Mute is per team, with no global mute-all control.
- Org member can sign in and still see zero workspaces until a workspace admin invites them.
- GitHub user tokens can expire while the Firebase session stays signed in.
- A workspace-only task has a Firestore document id, not an issue number. Webhooks must not treat that id as a GitHub issue.
- The stakeholder portal may still assume every task has a GitHub issue number and the old states `open`, `in_progress`, `in_review`, and `closed`.
- Closing a GitHub issue by hand writes `closed`. Manual completion in the app writes `completed`. Both are finished states.

## Unused pages, buttons, and stubs

| Surface | Current behavior |
| :--- | :--- |
| Calls tab | Placeholder. Calls start from team chat. |
| Team chat Search | Implemented for loaded messages. |
| Team chat Mute | Writes notification preferences. |
| Team info Audio / Video / Search | Wired to call start and chat search. |
| Workspace filter chips Recent / Favorites | Removed. All / Owned / Joined filter the list. |
| Profile subscription tile | Free plan label. |
| Chat attachment fallbacks | “Media/Document coming soon” only if pick callbacks are missing. Team chat passes them. |
| `AddRepoCollaboratorUseCase` | Throws `UnimplementedError`. |
| `lib/main_screen.dart` | Legacy shell. Routing uses `MainShell`. |
| Custom app bar menu/search | Callbacks are empty and the buttons are commented out. |
| Direct messages and Maps | Out of product scope. Do not build them. |
| Kanban and Razorpay | Still unbuilt. |

## Stakeholder portal contract

Do not change these without telling the portal owner:

- Collection: `Workspaces/{workspaceId}/Stakeholders/{stakeholderId}`
- Fields: `email`, `status`, `inviteToken`, `workspaceName`, `invitedBy`, `invitedAt`, `respondedAt`, `linkedAuthUid`, `lastNotifiedAt`
- `invitedBy` is a map with `firebaseUid` and optional `displayName`. Older docs may store a string.
- Status values: pending, accepted, rejected

PR #34 does not change that collection. It does change task documents: states may be `created`, `started`, `in_progress`, `completed`, or `closed`, and `github_issue_number` may be absent.

## Deploy checklist

1. Publish `firestore.rules`.
2. Deploy `start_team_call` so new calls store avatar URLs.
3. After PR #34 merges, deploy the GitHub webhook function.
4. Confirm Cloud Functions have secrets `AGORA_APP_ID` and `AGORA_APP_CERTIFICATE`.
5. Confirm the GitHub App setup URL points at `github_app_setup_callback`.
6. Connect the GitHub App from the workspace screen.
7. Confirm invited developers exist in workspace `memberUids` as GitHub ID strings.
