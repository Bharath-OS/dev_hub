# Stakeholder invite email setup (SMTP)

Stakeholder invite emails are sent by Cloud Functions when a Firestore
`Workspaces/{workspaceId}/Stakeholders/{stakeholderId}` document is created or
updated as a pending invite. Prefer free Gmail SMTP (no domain verification).
Resend remains a fallback when SMTP credentials are not set.

## Transport selection

1. If **both** `SMTP_USERNAME` and `SMTP_PASSWORD` are set → send via SMTP
2. Else if `RESEND_API_KEY` is set → send via Resend
3. Else → log and skip (function does not crash)

## Gmail app password

1. Enable [2-Step Verification](https://myaccount.google.com/security) on the Gmail account that will send invites.
2. Open [App passwords](https://myaccount.google.com/apppasswords) and create an app password (e.g. label `Dev Hub invites`).
3. Copy the 16-character password — this is `SMTP_PASSWORD`, not your normal Gmail password.

## Secrets / env

| Name | Required | Notes |
|------|----------|--------|
| `SMTP_USERNAME` | For SMTP | Gmail address (e.g. `you@gmail.com`) |
| `SMTP_PASSWORD` | For SMTP | Gmail app password |
| `SMTP_HOST` | No | Default `smtp.gmail.com` |
| `SMTP_PORT` | No | Default `587` (STARTTLS) |
| `STAKEHOLDER_INVITE_FROM_EMAIL` | No | Default `Dev Hub <{SMTP_USERNAME}>` when using SMTP |
| `RESEND_API_KEY` | Fallback only | Used only when SMTP credentials are missing |
| `STAKEHOLDER_PORTAL_BASE_URL` | No | Default `https://devhub-stakeholders.web.app` |

Set secrets (never commit them):

```bash
firebase functions:secrets:set SMTP_USERNAME
firebase functions:secrets:set SMTP_PASSWORD
# Optional fallback:
# firebase functions:secrets:set RESEND_API_KEY
```

Optional non-secret params (Firebase params / `.env` for emulator):

- `SMTP_HOST`, `SMTP_PORT`
- `STAKEHOLDER_INVITE_FROM_EMAIL`
- `STAKEHOLDER_PORTAL_BASE_URL`

## Redeploy these functions

After setting or rotating secrets:

```bash
firebase deploy --only functions:on_stakeholder_invite_created,functions:on_stakeholder_invite_updated
```

Invite link format (unchanged):

`https://devhub-stakeholders.web.app/invite?workspaceId={workspaceId}&inviteId={stakeholderId}&token={inviteToken}`
