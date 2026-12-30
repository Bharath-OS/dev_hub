# DevHub Cloud Functions

## Push notifications (Firestore triggers)

| Function | Trigger | Who gets notified |
|----------|---------|-------------------|
| `on_workspace_invitation_created` | `Workspaces/{ws}/Invitations/{id}` create | Invitee (`fcmToken` via GitHub login / id) |
| `on_member_team_added` | `Workspaces/{ws}/Members/{id}` write | Member when a new `team_ids` entry is added |
| `on_task_created` | `.../Tasks/{id}` create | Assignees (GitHub logins → `Users.githubUsername`) |
| `on_task_completed` | `.../Tasks/{id}` update | Creator when `state` becomes `closed` |

## Stakeholder invite emails (Firestore triggers)

| Function | Trigger | Action |
|----------|---------|--------|
| `on_stakeholder_invite_created` | `Workspaces/{ws}/Stakeholders/{id}` create | Sends invite email when `status` is `pending` |
| `on_stakeholder_invite_updated` | same path update | Sends when `status` is `pending` and `lastNotifiedAt` changed, or `rejected` → `pending` (re-invite) |

Invite link format (portal):

`https://devhub-stakeholders.web.app/invite?workspaceId={workspaceId}&inviteId={stakeholderId}&token={inviteToken}`

### Stakeholder email secrets / env

Prefer free **SMTP** (e.g. Gmail app password). Resend is optional fallback.
See [docs/stakeholder-invite-email-setup.md](../docs/stakeholder-invite-email-setup.md).

| Name | Required | Notes |
|------|----------|--------|
| `SMTP_USERNAME` | For SMTP | Firebase secret; sender login (e.g. Gmail address) |
| `SMTP_PASSWORD` | For SMTP | Firebase secret; Gmail app password (not account password) |
| `SMTP_HOST` | No | Default `smtp.gmail.com` |
| `SMTP_PORT` | No | Default `587` (STARTTLS) |
| `STAKEHOLDER_INVITE_FROM_EMAIL` | No | Default `Dev Hub <{SMTP_USERNAME}>` when using SMTP |
| `RESEND_API_KEY` | Fallback only | Used only when SMTP credentials are missing |
| `STAKEHOLDER_PORTAL_BASE_URL` | No | Default `https://devhub-stakeholders.web.app` |

```bash
firebase functions:secrets:set SMTP_USERNAME
firebase functions:secrets:set SMTP_PASSWORD
# Optional fallback:
# firebase functions:secrets:set RESEND_API_KEY
# Optional non-secret params (Firebase params / .env for emulator):
# SMTP_HOST, SMTP_PORT, STAKEHOLDER_INVITE_FROM_EMAIL, STAKEHOLDER_PORTAL_BASE_URL
```

Deploy only stakeholder triggers:

```bash
firebase deploy --only functions:on_stakeholder_invite_created,functions:on_stakeholder_invite_updated
```

Firestore path: `Workspaces/{workspaceId}/Stakeholders/{stakeholderId}` — **not** nested under Members or Invitations. Security rules: workspace admins read/write invites; invitees may update their own doc (email match via Auth token) from `pending` → `accepted` \| `rejected`.

### Deploy notifications

```bash
firebase deploy --only functions:on_workspace_invitation_created,functions:on_member_team_added,functions:on_task_created,functions:on_task_completed
```

Or deploy all functions:

```bash
firebase deploy --only functions
```

### Client requirements

1. Users must grant notification permission (requested on login / session restore).
2. `Users/{uid}.fcmToken` must be set (written by the Flutter app on auth).
3. Android 13+: `POST_NOTIFICATIONS` is declared in the app manifest.
4. Assignees are GitHub logins — they only receive pushes if they have logged into DevHub at least once (so a `Users` doc with matching `githubUsername` + `fcmToken` exists).

## `github_webhook`

HTTP function that syncs GitHub **pull request**, **pull request review**, and **issue** events into Firestore `Tasks`.

### Layout (clean architecture)

| Layer | Path | Role |
|-------|------|------|
| HTTP | `github_webhook/http/handler.py` | Firebase `Request` / `Response` adapter |
| Application | `github_webhook/application/webhook_processor.py` | Verify signature, dispatch events |
| Domain | `github_webhook/domain/*` | Pure rules (PR/issue → `state`, activities) |
| Data | `github_webhook/data/*` | `TaskStore` port + Firestore implementation |

Only **`github_webhook`** is deployed as the HTTP entry point (`functions/main.py`). Implementations live in `handle_github_webhook_request`; do not add a second deployed function name.

### Deploy (owner)

```bash
# From repo root — project: devhub-d1367
firebase use devhub-d1367

# Secret (choose one approach your team uses)
firebase functions:secrets:set GITHUB_WEBHOOK_SECRET
# Functions runtime must expose it as env GITHUB_WEBHOOK_SECRET (see Firebase param wiring for Python)

firebase deploy --only functions:github_webhook
```

Local / emulator:

```bash
export GITHUB_WEBHOOK_SECRET=your-strong-secret
```

### GitHub repo settings (owner)

1. Repo → **Settings** → **Webhooks** → **Add webhook**  
2. **Payload URL:** `https://<region>-devhub-d1367.cloudfunctions.net/github_webhook`  
3. **Content type:** `application/json`  
4. **Secret:** same value as `GITHUB_WEBHOOK_SECRET`  
5. **Events:** Pull requests, Pull request reviews, **Issues**  
6. After save, use **Recent deliveries** to confirm `200` and signature passes.

### Behavior

**Pull requests** (PR title/body must include `Fixes #N` / `Closes #N` / `Resolves #N`):

| GitHub action | Firestore `state` | Activity `type` |
|---------------|-------------------|-----------------|
| opened / reopened | `in_progress` | `prOpened` |
| closed + merged | `completed` | `prMerged` |
| closed, not merged | `in_progress` | `prClosed` |
| synchronize / edited | (linked_pr only) | `updated` |

**Pull request reviews:** `approved` → refreshes `linked_pr`, activity `prApproved`.

**Issues** (task doc id = issue number):

| Action | `state` | Activity |
|--------|---------|----------|
| closed | `completed` | `statusChanged` |
| reopened / opened | `open` | `statusChanged` |

Teams are resolved via collection-group query on `linked repo full name` and `linked repo id` (rename-safe).

## GitHub App (`dev-hub-github-app`)

| Function | Type | Role |
|----------|------|------|
| `github_app_setup_callback` | HTTP GET | Setup URL callback — validates `state`, writes `Workspaces/{id}.githubAppInstallation`, redirects to the app |
| `prepare_github_app_install` | Callable | Returns signed `state` + install URL for workspace admins |
| `refresh_github_app_installation` | Callable | Refreshes installation metadata, and discovers a GitHub-side install when `installationId` is missing |
| `sync_team_github` | Callable | Reconciles Firestore tasks with GitHub issues/PRs for a team's linked repo |
| `add_repo_collaborator` | Callable | Grants repository collaborator access with the GitHub App installation token |
| `create_github_issue` | Callable | Creates a repository issue with the GitHub App installation token |
| `update_github_issue` | Callable | Updates or closes a repository issue with the GitHub App installation token |
| `read_github_pull` | Callable | Reads a pull request with the GitHub App installation token |
| `list_org_app_repositories` | Callable | Lists repositories the GitHub App installation can access |

Webhook events handled on **`github_webhook`**: `installation` (created/deleted/suspend/unsuspend/new_permissions_accepted), `installation_repositories` (added/removed).

### Secrets / env (server only)

- `GITHUB_APP_ID` (Secret Manager)
- `GITHUB_APP_PRIVATE_KEY` (Secret Manager; PEM; use `\n` escapes if single-line)
- `GITHUB_WEBHOOK_SECRET` (Secret Manager; repo + app webhooks)

Optional plain env vars (set in `functions/.env` for local deploy/emulator — **not** Secret Manager; omit them to use defaults):

- `GITHUB_APP_STATE_SECRET` — optional HMAC key for setup `state`; falls back to `GITHUB_WEBHOOK_SECRET`
- `GITHUB_APP_SETUP_REDIRECT_URL` — optional deep-link base after setup callback; default `devhub://github-app`

### GitHub App settings (owner)

1. **Setup URL:** `https://<region>-devhub-d1367.cloudfunctions.net/github_app_setup_callback`
2. **Webhook URL:** same host as `github_webhook` (subscribe the app to installation + installation_repositories + existing PR/issue events)
3. App slug for installs: `dev-hub-github-app`
4. Repository permissions: Issues read and write, Pull requests read, Administration if collaborator grants are used.

**Team chat:** For `prOpened`, `prMerged`, `prClosed`, and `prApproved`, the processor also writes a `pullRequest` message to `Workspaces/{ws}/Teams/{team}/Messages` (fields: `prEvent`, `prTitle`, `prUrl`, `prNumber`, `prActorLogin`, `taskId`, `taskTitle`, `taskToStatus`) so the Flutter chat renders it as a task card.

### Tests

```bash
cd functions
pip install -r requirements-dev.txt
PYTHONPATH=. pytest tests -q
```
