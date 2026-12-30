# Group team calls

Team voice and video calls support **1:1**, **selected members**, and **entire-team (group)** flows from team chat.

## Access control

Every workspace member may start a voice or video call with anyone on the team, whatever their role. `start_team_call` only checks that the caller belongs to the workspace.

## Firestore shape

| Field | Purpose |
|-------|---------|
| `callerUid` / `callerName` | Initiator |
| `calleeUid` / `calleeName` | Primary display target (first invitee or group label) |
| `inviteeUids[]` / `inviteeNames[]` | All rung teammates (Firebase Auth uids) |
| `inviteMode` | `one_to_one`, `selected`, or `entire_team` |
| `participantResponses` | Per-invitee `accepted` / `declined` for group calls |
| `status` | `ringing` → `accepted` / `declined` / `missed` / `ended` |

## Callable APIs

| Function | Role |
|----------|------|
| `start_team_call` | Creates call doc, resolves invitees on dev_hub, membership check |
| `agora_rtc_token` | RTC token per participant |
| `on_team_call_ringing` | FCM fan-out to all `inviteeUids` |

## Client UX

- Centered avatars, bottom control bars, outgoing **90s** no-answer timeout
- Injectable `CallRingtoneService` (outgoing ringback + incoming ringtone)
- Video: local preview while ringing; flip camera on outgoing and in-call screens

## Deploy after merge

1. `firebase deploy --only functions:start_team_call,functions:on_team_call_ringing,functions:agora_rtc_token`
2. `firebase deploy --only firestore:rules,firestore:indexes`
## Agora configuration

`agora_rtc_token` reads both values from Secret Manager:

```bash
firebase functions:secrets:set AGORA_APP_ID
firebase functions:secrets:set AGORA_APP_CERTIFICATE
```

Do not also put `AGORA_APP_ID` in `functions/.env`. Firebase rejects a deploy when the same name is both an env var and a secret.
