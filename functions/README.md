# DevHub Cloud Functions

## Push notifications (Firestore triggers)

| Function | Trigger | Who gets notified |
|----------|---------|-------------------|
| `on_workspace_invitation_created` | `Workspaces/{ws}/Invitations/{id}` create | Invitee (`fcmToken` via GitHub login / id) |
| `on_member_team_added` | `Workspaces/{ws}/Members/{id}` write | Member when a new `team_ids` entry is added |
| `on_task_created` | `.../Tasks/{id}` create | Assignees (GitHub logins → `Users.githubUsername`) |
| `on_task_completed` | `.../Tasks/{id}` update | Creator when `state` becomes `closed` |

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
| opened / reopened | `in_review` | `prOpened` |
| closed + merged | `closed` | `prMerged` |
| closed, not merged | `in_progress` | `prClosed` |
| synchronize / edited | (linked_pr only) | `updated` |

**Pull request reviews:** `approved` → refreshes `linked_pr`, activity `prApproved`.

**Issues** (task doc id = issue number):

| Action | `state` | Activity |
|--------|---------|----------|
| closed | `closed` | `statusChanged` |
| reopened / opened | `open` | `statusChanged` |

Teams are resolved via collection-group query on `linked repo full name` (unchanged field name).

**Team chat:** For `prOpened`, `prMerged`, `prClosed`, and `prApproved`, the processor also writes a `pullRequest` message to `Workspaces/{ws}/Teams/{team}/Messages` (fields: `prEvent`, `prTitle`, `prUrl`, `prNumber`, `taskId`, `taskTitle`) so the Flutter chat renders PR cards.

### Tests

```bash
cd functions
pip install -r requirements-dev.txt
PYTHONPATH=. pytest tests -q
```
