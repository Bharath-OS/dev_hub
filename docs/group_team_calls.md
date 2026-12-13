# Group team calls (deferred)

Feature 6 ships **1:1 voice and video** calls from team chat. A future group-call release can extend the same primitives without rewriting Agora wiring.

## Planned shape

| Piece | 1:1 (shipped) | Group (future) |
|-------|----------------|----------------|
| Firestore | `Teams/{team}/Calls/{callId}` with `callerUid` + `calleeUid` | Same collection with `participantUids[]` + `role` map |
| Token CF | `agora_rtc_token` per uid | Same endpoint; each participant joins one channel |
| Push | `incoming_call` to single callee | Fan-out to all invited uids (respect mute prefs) |
| UI | Incoming / outgoing / in-call | Add grid layout + participant strip on in-call screen |

## Why deferred

Group calls need SFU-style UX (active speaker, layout, reconnection) and more careful state sync. Keeping 1:1 on a dedicated call document keeps the hub demo stable while the schema leaves room for `participantUids` later.