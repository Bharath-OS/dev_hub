# Issues, edge cases, and unused UI

Analysis date: 23 December 2026

This report covers bugs, edge cases, and screens or controls that look available but are unfinished. Items marked **fixed in this branch** were repaired while scanning.

## Bugs found from device testing

### Stakeholders list crash

The Stakeholders screen showed:

`type 'Map<String, dynamic>' is not a subtype of type 'String?'`

Firestore rules require `invitedBy` to be a map with `firebaseUid`. The mobile client wrote a raw UID string and parsed `invitedBy` as a string. Existing map documents crashed the list. New invites could also fail rules.

**Fixed in this branch:** parse string or map; write the map shape; include the inviter display name.

### GitHub App banner after a GitHub-side install

Workspace info reads connection state only from `Workspaces/{id}.githubAppInstallation`. A missing field is treated as not connected. Installing `dev-hub-github-app` from GitHub, without starting Connect from DevHub, never writes that field. The setup callback also requires the signed `state` created by `prepare_github_app_install`.

**Fixed in this branch:** banner copy now says the workspace is not linked, and Connect starts the signed install URL. Refresh still cannot discover a manual install.

### Video call preview, avatar, and ringing timer

Outgoing and in-call screens created a second Agora engine for `AgoraVideoView`. Preview and join happened on the session controller engine. The camera indicator could be on while the UI showed a blank/white preview and initials.

The ringing screen started a call timer immediately. Call avatars never received a profile photo URL. Users documents are readable only by the signed-in user, so photos have to travel on the call document.

**Fixed in this branch:** video views use the session engine; ringing no longer shows a timer; local and remote avatars use profile photos when available. `start_team_call` now stores avatar URLs. Deploy that function for remote photos on new calls.

### Calls fail even with `--dart-define=AGORA_APP_ID`

The client App ID only initializes the local Agora SDK. Joining a channel needs a token from `agora_rtc_token`. That function requires both `AGORA_APP_ID` and `AGORA_APP_CERTIFICATE` in the Cloud Functions environment. The certificate is a function secret. A client dart-define alone cannot mint a token.

If the callee never signed into DevHub, `start_team_call` returns `no_invitees_on_app`. Only workspace admins and team leads can start calls.

### Developer login: Firestore permission denied on Workspaces

Workspace list queries `memberUids` and `adminUids` with the caller's GitHub ID as a string. Rules allow the list only when the signed-in `Users/{uid}` profile has `githubId` and that ID is in those arrays.

Common remaining causes:

- Updated `firestore.rules` are in the repo / PR #31 but not deployed to Firebase
- The developer account is an org member but was never added to the workspace `memberUids`
- `memberUids` stored a username or a numeric ID instead of the GitHub ID string
- The signed-in GitHub account is not the invited account

PR #31 already relaxed list rules and queries both membership arrays. Those rules do nothing until they are published.

### Contrast and hardcoded light colors

Several screens still used light-only heading and surface colors. Chat app bar, GitHub App card, and team info now follow the active theme. A full pass over every remaining hardcoded color is still open.

## Other code issues

| Issue | Why it matters |
| :--- | :--- |
| GitHub OAuth requests `repo` and `admin:org` for every login | Highest-privilege user tokens are hard to publish and risky if leaked. |
| GitHub access token was printed with `debugPrint` | **Fixed in this branch.** Tokens must never be logged. |
| `adminUids` parsed with `cast<String>()` | Numeric IDs in Firestore could crash workspace parsing. **Fixed in this branch** by mapping with `toString()`. |
| Stakeholder invite wrote `invitedBy` as a string | Rules and invite email code expect a map. **Fixed in this branch.** |
| `refresh_github_app_installation` returns early with no `installationId` | Users who installed on GitHub first get no recovery path except Connect. |
| Call token errors were easy to misread | In-call now surfaces the function message, which includes missing Agora configuration. |
| Workspace list depends on deployed rules | Local app builds can still hit permission-denied against old production rules. |
| README Firestore rules are outdated | README still shows lowercase `workspaces/{id}/members/{auth.uid}` rules that do not match the live schema. |
| Profile name overwrite on re-login | Previously reported; still worth a dedicated auth regression check. |

## Edge cases still unhandled

- Developer is invited in GitHub but `EnsureSelfOnTeam` / `memberUids` repair fails, so the workspace never appears.
- Workspace `memberUids` contains mixed types; list queries use a string GitHub ID.
- GitHub App installed on the org, but the workspace repository was not granted (`repositorySelection: selected`).
- GitHub App setup callback expires or is opened without `state`.
- Stakeholder invite email send fails after the Firestore doc is created.
- Call invitee has a GitHub membership but no Firebase user yet.
- Group call: one invitee accepts, others decline; UI still uses a single remote video pane.
- Call accepted on another device while the ringing screen is open.
- Chat search cannot find older messages that were never loaded into the current watch window.
- Mute is per team, but there is no global “mute all chats” control.
- Org member can sign in and still see zero workspaces until a workspace admin invites them.
- Token expiry: GitHub user tokens can expire or be revoked while the Firebase session stays signed in. API calls then fail until the user signs in again.

## Unused pages, buttons, and stubs

| Surface | Current behavior |
| :--- | :--- |
| Calls tab | Placeholder. Calls start from team chat. |
| Team chat Search | **Implemented in this branch** for loaded messages. |
| Team chat Mute | Already implemented; it writes notification preferences. |
| Team info Audio / Video / Search | **Wired in this branch** to call start and chat search. |
| Workspace filter chips Recent / Favorites | Removed until those lists exist. All / Owned / Joined now filter. |
| Profile subscription tile | Fake Premium plan. **Replaced** with a Free plan label. |
| Chat attachment fallbacks | “Media/Document coming soon” only if a caller forgets to pass pick callbacks. Team chat already passes them. |
| `AddRepoCollaboratorUseCase` | Throws `UnimplementedError`. |
| `lib/main_screen.dart` | Legacy shell; routing uses `MainShell`. |
| Custom app bar menu/search | Callbacks are empty and the buttons are commented out. |
| README Kanban, DMs, Maps, Razorpay | Documented, not built. |

## Deploy checklist after merge

1. Publish `firestore.rules`.
2. Deploy `start_team_call` so new calls store avatar URLs.
3. Confirm Cloud Functions have `AGORA_APP_ID` and secret `AGORA_APP_CERTIFICATE`.
4. Confirm the GitHub App setup URL points at `github_app_setup_callback`.
5. Connect the GitHub App from the workspace screen, not only from GitHub settings.
6. Confirm invited developers exist in workspace `memberUids` as GitHub ID strings.
