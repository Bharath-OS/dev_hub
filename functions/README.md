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

HTTP function that syncs GitHub pull-request events into Firestore `Tasks`.

### Deploy

```bash
# Set the webhook secret (Firebase Functions config / Secret Manager)
firebase functions:secrets:set GITHUB_WEBHOOK_SECRET

firebase deploy --only functions:github_webhook
```

If you prefer env vars locally:

```bash
export GITHUB_WEBHOOK_SECRET=your-strong-secret
```

### GitHub repo settings

1. Repo → Settings → Webhooks → Add webhook  
2. **Payload URL:** `https://<region>-<project-id>.cloudfunctions.net/github_webhook`  
3. **Content type:** `application/json`  
4. **Secret:** same as `GITHUB_WEBHOOK_SECRET`  
5. Events: **Pull requests**, **Pull request reviews**

### Behavior

- Parses `Fixes #N` / `Closes #N` / `Resolves #N` from PR title/body  
- Finds teams by `linked repo full name`  
- Updates `Workspaces/{ws}/Teams/{team}/Tasks/{N}` with `linked_pr` + `state`  
- Appends `Activities` under that task  

Developers should mention the issue number in the PR body (e.g. `Fixes #42`) so DevHub can link it.
