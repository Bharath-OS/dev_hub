# DevHub Cloud Functions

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
