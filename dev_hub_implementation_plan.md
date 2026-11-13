# DevHub Implementation Plan

**Working title (reframe):** WhatsApp for Developers — chat-first teams with GitHub-native tasks  
**Date:** 1 Nov 2026  
**Horizon:** 2 weeks (high-focus) + optional stretch  
**Current evidence baseline:** `README.md`, `PROJECT_COMPLETION_REPORT.md`, `pubspec.yaml`, `lib/features/*`, `lib/main.dart`, `lib/main_screen.dart`

---

## 0. Honest verdict (read this first)

### Are you building the wrong project?

**No.** You are not wasting your time *as a learning / portfolio project*.

Reviewers who say “Jira already exists” are judging DevHub as a **startup product**. That frame is unfair and incomplete:

| Frame | Verdict |
| :--- | :--- |
| “Will this kill Jira?” | No. Do not pitch that. |
| “Does this teach Flutter + APIs + auth + CRUD + realtime?” | Yes — and you already have real GitHub + Firebase + Supabase wiring. |
| “Is the current product story coherent?” | Partially. README sells Slack+Jira+GitHub; code is ~45% of that story. |
| “Should you abandon ~40–45% work?” | **No.** Reframe and finish a *demo-ready vertical slice*. |

Your instinct is correct: the goal is **skill proof**, not market disruption. Recruiters hire for *evidence you shipped real integrations*, not for inventing a new category.

### What actually feels “dumb” right now

The project does not feel dumb because chat+tasks is a bad idea. It feels dumb because of **three concrete mismatches**:

1. **Promise vs reality** — README roadmap marks Agora, Razorpay, Maps, FCM, DMs, Kanban as done; code says otherwise. That gap will hurt you in interviews if a reviewer clones the repo.
2. **Product friction before value** — Org picker → admin gate → workspace create → team create → empty chat. WhatsApp gives value in under 10 seconds. DevHub asks for GitHub Org admin before the first message.
3. **Over-architecture for incomplete features** — Clean Architecture + BLoC + Riverpod + GetX (declared) + `go_router` (declared but unused) while chat is still an in-memory `List` in `TeamChatScreen`. Complexity without a closed loop.

### WhatsApp-for-Developers reframe — yes, do this

**Strongly recommended.** It fixes positioning and UI IA at once.

| WhatsApp Communities | DevHub mapping |
| :--- | :--- |
| Community | Workspace (linked GitHub Org + primary repo) |
| Announcement / Groups | Teams (GitHub Team + repo scope) |
| Group chat | Team chat (Firestore realtime) — **home surface** |
| Group info / events | Tasks board attached to the team |
| Status / Calls tab | Later: Calls (Agora) — do **not** block week 1–2 |
| Profile | Profile + org switch |

**One-line pitch for recruiters:**

> “DevHub is WhatsApp for developer teams: Communities map to GitHub orgs, groups map to teams, and every task is a real GitHub Issue that stays in sync.”

That is differentiated from Jira. Jira is a work tracker with chat bolted on. You are **chat-first with GitHub as the source of truth**.

---

## 1. Understanding checkpoint (flutter-app-workflow preflight)

### Current behavior (evidence)

- Auth via Firebase + GitHub OAuth works; org selection exists (`ChooseOrgScreen`); non-admins hit `MemberOnlyScreen` friction.
- Workspaces / teams / invites / issue create → GitHub + Firestore are largely implemented with Clean Architecture.
- Team “chat” UI exists but messages are ephemeral (`TeamChatScreen` → `_messages = []`).
- Bottom nav: Workspace + Profile real; **DMs / Tasks / Calls are placeholders** (`MainClass`).
- `go_router` is in `pubspec.yaml` but navigation is `Navigator.push` everywhere.
- Agora / Razorpay / Maps / FCM packages are **not** in `pubspec.yaml` yet (README ahead of code).
- Secrets currently initialized in `main.dart` (Supabase URL/key) — move to env before demos/public repo polish.

### Intended behavior (2-week target)

A reviewer can:

1. Sign in with GitHub  
2. Open a Community (workspace) → open a Group (team)  
3. Send a **persisted** realtime message  
4. Create a task that becomes a **real GitHub Issue**  
5. See tasks in a simple board / list tied to that group  
6. Explain architecture + one webhook or sync story (even if webhook is stubbed with a documented manual path)

### In scope (2 weeks)

- Product IA reframe (chat-first)
- Chat domain/data/BLoC + Firestore
- Task UX polish (list → light Kanban) + task detail skeleton
- Fix critical auth/profile bugs
- Demo script + README honesty pass
- One optional “wow” stretch: FCM **or** simple webhook status update — not both unless ahead of schedule

### Out of scope (do not start in 2 weeks unless core demo is solid)

- Full Agora video + CallKit  
- Razorpay recurring subscriptions  
- Google Maps location pins  
- Stakeholder web portal / Copilot / desktop  
- Perfect Clean Architecture purity on every screen  
- Full DM product (ship a **minimal** DM stub only if chat is done)

### Supported root cause of “overcomplicated”

Not bad coding — **feature breadth + admin-first onboarding + three state managers + aspirational README** before closing the core chat↔task loop.

---

## 2. What impresses recruiters (with only 2 weeks)

Recruiters / hiring managers for Flutter roles care about this order:

1. **A runnable demo** with a clear story (90-second screen recording)  
2. **Real external API integration** you can explain (you already have GitHub)  
3. **Realtime** (Firestore chat) working end-to-end  
4. **Clean, honest README** — architecture diagram + *accurate* status  
5. **One hard problem solved well** (e.g. GitHub Issue ↔ Firestore task sync)  
6. Tests on the critical path (auth mapping, chat send, issue create)  
7. Nice-to-haves: payments, WebRTC, maps — impressive *only if* core works

### Portfolio narrative (use this)

> “I built a chat-first developer collaboration app. Workspaces mirror GitHub orgs. Creating a task creates a GitHub Issue via the REST API and mirrors it in Firestore. Team chat is realtime on Firestore. I used Clean Architecture with BLoC for chat and Riverpod for task streams.”

Do **not** lead with “alternative to Jira.”

### Demo video checklist (ship this even if features are thin)

1. GitHub login  
2. Open Community → Group chat (send message, show on second device / second account if possible)  
3. Create task → open the Issue on github.com  
4. Move task status in-app → show Firestore update  
5. (Optional) Webhook or simulated PR event updates status  

---

## 3. Cut / keep / defer matrix

| Feature | Decision | Why |
| :--- | :---: | :--- |
| GitHub OAuth + org link | **Keep** | Core identity; already strong |
| Workspace + Team CRUD | **Keep** | Maps to Communities / Groups |
| Admin-only hard gate | **Soften** | Huge UX friction; allow member browse with limited actions |
| Team chat (Firestore) | **Must finish** | Heart of WhatsApp reframe |
| Voice messages | **Defer** | UI exists; wire later with `record` + Supabase |
| Image in chat | **Thin slice** | `image_picker` + Supabase already in stack |
| Tasks → GitHub Issues | **Keep + polish** | Best recruiter differentiator |
| Full 4-column Kanban drag-drop | **Light version** | Status chips / columns without perfect drag if time-boxed |
| My Tasks tab | **Week 2 if time** | High demo value, medium effort |
| DMs | **Minimal or stub** | After team chat works |
| FCM | **Stretch** | One notification type only |
| Agora calls | **Defer** | High effort, low demo ROI in 2 weeks |
| Razorpay | **Defer or fake UI** | Real payments need backend verification; don’t rush |
| Google Maps | **Cut from v1 pitch** | Weak fit for “WhatsApp for Devs” |
| GetX | **Remove from architecture story** | Unused complexity |
| go_router | **Adopt lightly OR drop from README** | Pick one navigation story |

---

## 4. Architecture decisions (simplify without rewrite)

### Keep

- Feature-first folders under `lib/features/`
- Domain repositories + `Either<Failure, T>` where already used
- Firestore + GitHub dual-write pattern for issues (already in `IssueRepositoryImpl`)
- **BLoC for chat** (event stream, send failures, typing)
- **Riverpod for tasks** (already started with `tasksProvider`)

### Change

1. **Drop GetX from the stack narrative** — do not add GetX controllers. Navigation/UI: Flutter + (optional) go_router only.  
2. **Do not rewrite working BLoC workspaces/teams into Riverpod** in the next 2 weeks. Mixed state is fine if boundaries are clear.  
3. **Chat-first IA** — bottom nav should feel like WhatsApp:
   - **Chats** (communities + groups list)  
   - **Tasks** (my tasks)  
   - **Calls** (placeholder OK)  
   - **Profile**  
   Workspace “dashboard with stats cards” becomes secondary (Community info), not the home.  
4. **One navigation approach** — either wire `go_router` for main tabs + team chat deep link, or remove it from README until used.  
5. **Secrets** — move Supabase / any keys out of `main.dart` into `--dart-define` or `envied` / flutter_dotenv; rotate any keys that were committed.

### Suggested information architecture (WhatsApp-like)

```
Chats tab
├── Community: "Acme Org"                    ← workspace
│   ├── Announcements (optional later)
│   ├── Group: "Frontend"                    ← team → TeamChatScreen
│   │     ├── Messages (Firestore)
│   │     └── Tasks (icon in app bar → TeamTasksScreen)
│   └── Group: "Backend"
└── (later) Direct messages

Tasks tab
└── My open issues across communities

Profile
└── Switch organization / subscription stub / logout
```

---

## 5. Feature design guides (how each feature *should* work)

Each section: **problem → target UX → data contract → state → packages → acceptance**.

---

### 5.1 Auth & organization (soften friction)

**Current problem**  
Member-only hard stop and mandatory org ceremony before any chat value.

**Target UX (WhatsApp-like)**

1. Splash → if session valid → **Chats**  
2. If no `currentOrganizationLogin` → org picker (keep)  
3. If user is **member** (not admin): allow enter in **read/participate** mode  
   - Can open groups they belong to, chat, see tasks  
   - Cannot create workspace / team / invite (hide or disable with reason)  
4. Reserve `MemberOnlyScreen` only when user has **zero** usable orgs

**Data**

- Keep `UserEntity` + `GitHubOrgInfo`  
- Persist `currentOrganizationLogin`  
- Fix re-login display-name overwrite (known bug): if Firestore has custom `displayName`, do not replace with GitHub profile name

**State**  
Existing `AuthBloc` — extend events; do not rewrite.

**Packages**  
Already: `firebase_auth`, `cloud_firestore`, `flutter_secure_storage`, `dio`.

**Acceptance**

- [ ] Custom display name survives re-login  
- [ ] Member can reach Chats without admin rights  
- [ ] Admin can create workspace/team  

---

### 5.2 Communities & Groups (Workspace & Teams)

**Current problem**  
Home is a workspace dashboard (Slack/Jira energy), not a chat list.

**Target UX**

- **Chats tab** lists Communities (workspaces for current org)  
- Expanding a Community shows Groups (teams) — WhatsApp Communities pattern  
- Tap Group → full-screen chat  
- Long-press / info → members, linked repo, tasks  

**Data (keep existing Firestore shape; don’t migrate unless required)**

```
workspaces/{workspaceId}
  teams/{teamId}
  members/{uid}
```

GitHub: Org ↔ workspace, Team API ↔ team (already implemented).

**State**  
Keep `WorkspaceBloc` / `WatchTeamBloc` / `TeamsBloc`.

**Packages**  
No new packages.

**Acceptance**

- [ ] Chats tab shows communities + groups without opening a separate “dashboard-first” flow  
- [ ] Create Community / Group still dual-writes GitHub where applicable  
- [ ] Empty states teach the next action (“Create a group to start chatting”)  

**Simplify**

- Defer Workspace Detail Activity tab, hardcoded milestones, fake progress `0.65`  
- Either remove fake stats or compute real counts (teams length, open tasks count only)

---

### 5.3 Realtime Team Chat (priority #1)

**Current problem**  
UI-only; `TeamChatScreen` holds local list; `lib/features/chat/domain` empty; no BLoC.

**Target UX**

- Open group → messages stream live  
- Send text → optimistic UI → Firestore write → confirm/fail  
- Show date chips; basic delivery state (sending / sent / failed)  
- App bar: group name, tasks shortcut, (later) call icon disabled or hidden  
- Attachments week-1: **images only**; voice/docs as “coming soon” disabled actions (honest UI)

**Data contract**

```
workspaces/{workspaceId}/teams/{teamId}/messages/{messageId}
  id, senderId, senderName, senderAvatarUrl,
  type: text | image | system | pr_event,
  text?, mediaUrl?,
  createdAt (server timestamp),
  status: sending | sent | failed  // client-only for optimistic; store sent
```

Security: reuse workspace membership checks in `firestore.rules`.

**Domain slice (minimal, not ceremonial)**

```
domain/
  entities/message_entity.dart
  repository/chat_repository.dart
  usecases/watch_messages.dart
  usecases/send_text_message.dart
data/
  models/message_model.dart
  datasources/chat_firestore_datasource.dart
  repository/chat_repository_impl.dart
presentation/
  bloc/chat_bloc.dart  // Watch, Send, Retry
```

**State flow**

```
TeamChatScreen
  → ChatBloc(WatchMessages(team))
  → states: loading | loaded(messages) | error
  → SendMessage(text) optimistic append
```

**Packages**

| Need | Package | Notes |
| :--- | :--- | :--- |
| Realtime DB | `cloud_firestore` | Already |
| Images | `image_picker`, `cached_network_image` | Already |
| Upload | `supabase_flutter` | Already |
| Voice (later) | `record`, `audioplayers` | Add only when wiring voice |
| Optional chat kit | **Avoid** Stream/Sendbird for portfolio | Building Firestore chat is the learning goal |

**Do not** integrate Stream Chat / Twilio for this project — you would hide the skill you want to prove.

**Acceptance**

- [ ] Kill app → reopen → messages still there  
- [ ] Two users / two sessions see the same stream  
- [ ] Failed send shows retry  
- [ ] No messages lost on rotation (Bloc provided above screen)  

---

### 5.4 Tasks = GitHub Issues (priority #2)

**Current problem**  
Create works; list exists; no Kanban; no detail page; no webhook sync; My Tasks placeholder.

**Target UX (chat-adjacent, not Jira clone)**

- From group chat app bar → **Tasks**  
- List or **simple board** with columns: `todo` / `in_progress` / `in_review` / `done`  
- Create task sheet (existing) → GitHub Issue + Firestore  
- Tap task → Detail: title, body, assignee, status, link to GitHub (`html_url`)  
- Status change updates Firestore; best-effort GitHub labels or issue state  

**Kanban scope for 2 weeks**

- Horizontal `PageView` or `Row` of columns with cards  
- Move via status dropdown or drag **if** free time  
- Do **not** build full Jira workflows, story points, sprints

**Data**  
Keep dual-write in `IssueRepositoryImpl`. Ensure `state` field is first-class in Firestore model.

**Webhook (honest plan)**

| Option | Effort | Recruiter value |
| :--- | :---: | :--- |
| A. Supabase Edge Function receives GitHub `pull_request` → updates Firestore task | Medium | High |
| B. Document + stub: manual “Sync from GitHub” button that fetches issue/PRs | Low | Medium |
| C. Fake auto-move in client only | Low | **Avoid** (dishonest) |

**Recommendation:** Aim for **A** if chat is done by day 8; else ship **B** with clear README.

**Packages**

| Need | Package / API |
| :--- | :--- |
| HTTP | `dio` (have) |
| UI board | Pure Flutter / optional `appflowy_board` — prefer pure Flutter to save learning cost |
| Webhook | Supabase Edge Function (Deno) — already in README architecture |

**Acceptance**

- [ ] Create task → visible on github.com/issues  
- [ ] Status change visible in board without restart  
- [ ] Task detail opens GitHub in browser  
- [ ] README documents sync behavior accurately  

---

### 5.5 Membership & invites

**Current problem**  
Strong GitHub collaborator invite path; one usecase still `UnimplementedError`; invite UI may show pending users as members.

**Target UX**

- Invite from Community info (admin)  
- Pending invites labeled **Pending** (WhatsApp group invite energy)  
- Members list = accepted only  

**Packages**  
None new — GitHub Collaborators / Org invitation APIs already used.

**Acceptance**

- [ ] `AddRepoCollaboratorUseCase` implemented  
- [ ] Pending ≠ member in UI  

---

### 5.6 Direct messages (optional thin slice)

**Only after team chat works.**

**Minimal viable DM**

- Collection `dms/{sortedUidA_uidB}/messages`  
- Chats tab section “Personal”  
- Text only  

**Skip** voice, groups, disappearing messages.

---

### 5.7 Push notifications (stretch)

**Thin slice only**

- FCM token saved on user doc  
- Notify on new team message when app backgrounded  
- Tap → open that team chat  

**Packages:** `firebase_messaging`, `flutter_local_notifications`

**Skip** fancy topic taxonomy and rich media notifications.

---

### 5.8 Audio / video calls (defer)

**Do not start in 2 weeks** unless core demo is done and you still have 3+ free days.

When you do:

| Layer | Choice |
| :--- | :--- |
| Media | `agora_rtc_engine` (free tier) |
| Tokens | **Must** be minted server-side (Supabase function) — never ship App Certificate in the client |
| Incoming UI | `flutter_callkit_incoming` (hard on iOS — expect pain) |

**Portfolio alternative with less pain:** “Start audio call” creates an Agora channel for users already in the group chat screen (no CallKit). Still impressive if stable.

---

### 5.9 Payments (defer or honest stub)

Razorpay recurring + feature gating needs:

- Backend order/subscription creation  
- Webhook signature verify  
- Firestore entitlement write  

**For 2 weeks:** Profile shows “Free plan” + “Pro — coming soon” **or** a test-mode single charge **only** if you already know Razorpay. Do not block chat/tasks on this.

**Packages later:** `razorpay_flutter` + Supabase function for signature verify.

---

### 5.10 Location / Maps

**Cut from v1 story.** Weak “WhatsApp for Devs” fit. Revisit only as a chat message type later.

---

## 6. App flows (per feature) — vertical slices

### Flow A — First launch to first message

```
Splash
  → AuthScreen (GitHub)
  → ChooseOrgScreen
  → ChatsTab (communities)
  → Open / create Group
  → TeamChatScreen
  → Send text (Firestore)
```

**Evidence:** message doc exists in Firestore; second client receives snapshot.

### Flow B — Task from chat context

```
TeamChatScreen → Tasks icon
  → TeamTasksScreen (board/list)
  → FAB Create
  → CreateTaskBottomSheet
  → GitHub Issue created + Firestore mirror
  → Card appears under To Do
  → Open detail → "View on GitHub"
```

### Flow C — Admin invite

```
Community info → Invite
  → Search GitHub users
  → Collaborator invite API
  → Pending row in members
```

### Flow D — Member (non-admin) happy path

```
Login → Choose org (member) → Chats
  → Open existing group → read/write messages
  → Create task if repo permission allows; else show GitHub permission error clearly
```

---

## 7. Two-week execution plan

Assume ~4–6 focused hours/day. Adjust dates to your calendar.

### Week 1 — Make the product real

| Day | Focus | Exit criteria |
| :---: | :--- | :--- |
| 1 | Fix auth displayName bug; soften member gate; secrets out of `main.dart` | Member can enter app; name stable |
| 2–3 | Chat domain + Firestore datasource + `ChatBloc`; replace in-memory list | Persisted text chat works |
| 4 | Image messages thin slice (optional if day 3 slipped) | Or skip; keep text solid |
| 5 | Chats-tab IA (communities → groups); hide/replace useless placeholders | Home feels WhatsApp-like |
| 6–7 | Buffer / polish chat empty states, errors, rules | Demo Flow A reliably |

### Week 2 — Differentiator + demo polish

| Day | Focus | Exit criteria |
| :---: | :--- | :--- |
| 8–9 | Task board columns + task detail + status updates | Flow B works |
| 10 | My Tasks tab **or** webhook thin slice (pick one) | Extra talking point |
| 11 | Fix invite pending bug; implement missing collaborator usecase | Membership honesty |
| 12 | README rewrite (honest status) + architecture section + demo script | No false ✅ |
| 13–14 | Record demo; unit tests for `SendMessage` + `CreateIssue`; bug bash | Ship candidate |

### Explicit parking lot (after 2 weeks)

1. Voice messages (`record` + Supabase)  
2. Agora 1:1 audio (no CallKit first)  
3. FCM deep links  
4. Razorpay test subscription  
5. Full go_router migration  
6. Kanban drag-and-drop polish  
7. PR event cards driven by webhooks  

---

## 8. Package / free API cheat sheet

| Capability | Recommended | Free tier notes | Avoid for now |
| :--- | :--- | :--- | :--- |
| Auth | Firebase Auth + GitHub provider | Generous | Custom OAuth server |
| DB / realtime | Cloud Firestore | Spark limits OK for demo | Rolling your own WS |
| Storage | Supabase Storage | Free tier OK | Firebase Storage *and* Supabase together for same files |
| GitHub | REST API + PAT/OAuth scopes you have | Free | GraphQL rewrite |
| Chat UI kit | Your widgets | — | stream_chat_flutter (hides learning) |
| Voice note | `record` + `audioplayers` | — | — |
| Push | FCM | Free | OneSignal (extra vendor) |
| Calls | Agora | Free minutes | raw WebRTC from scratch |
| Payments | Razorpay test mode | Test keys | Shipping real charges without backend verify |
| Maps | — | — | google_maps in v1 |
| Env | `flutter_dotenv` or `--dart-define` | — | Hardcoded keys in git |

---

## 9. Over-engineering guardrails (print next to monitor)

1. **No new state-management package.**  
2. **No new feature folder until chat messages persist.**  
3. **No README checkbox until a reviewer can click it in the app.**  
4. **Prefer deleting fake stats over building milestone systems.**  
5. **One vertical slice per day > five unfinished layers.**  
6. **If a usecase is a pass-through to repository with no logic, it’s OK — don’t invent domain complexity.**  
7. **WhatsApp rule:** if a screen doesn’t help send a message or close a task, it’s secondary.

---

## 10. README honesty patch (do this on day 12)

Replace aspirational ✅ roadmap with something like:

| Status | Feature |
| :---: | :--- |
| ✅ | GitHub OAuth, org selection, workspaces, teams, invites |
| ✅ | Create task → GitHub Issue + Firestore |
| ✅ | Realtime team chat (text) |
| 🔄 | Kanban board / My Tasks |
| ⏳ | FCM, DMs, Agora, Razorpay |

Hiring managers respect accurate READMEs. Inflated ones get exposed in the first clone.

---

## 11. Suggested Definition of Done (2-week MVP)

The project is **not** done when every README feature exists. It is done when:

1. Chat-first navigation works  
2. Realtime group chat persists  
3. Tasks create real GitHub Issues and list/board updates  
4. Critical bugs (display name, pending invites) fixed  
5. Honest README + 90s demo video  
6. You can explain on a whiteboard: auth token → Dio → GitHub; message → Firestore stream; issue dual-write  

That is enough to defend the project against “Jira already exists.”

---

## 12. Final recommendation

| Question | Answer |
| :--- | :--- |
| Wrong project? | **No** — wrong *positioning* and *scope*, not wrong idea |
| Continue? | **Yes** |
| Rebuild from scratch? | **No** |
| WhatsApp-for-Devs reframe? | **Yes — do it** |
| Biggest risk in 2 weeks? | Chasing Agora/Razorpay/Maps instead of finishing chat |
| Best recruiter flex you already have? | GitHub Org/Team/Issue API dual-write |
| Best next flex? | Firestore realtime chat wired to those teams |

**Continue DevHub.** Reframe it. Finish the chat↔task loop. Be honest in the README. Defer the rest.

---

## Appendix A — Quick file ownership map (current → next)

| Area | Current owners | Next work |
| :--- | :--- | :--- |
| Auth | `features/auth/**` | Soft member gate; displayName fix |
| Communities | `features/workspace/**` | Chats-tab presentation; less dashboard |
| Groups | `features/teams_management/**` | Keep; chat entry already `TeamDetailScreen` |
| Chat | `features/chat/**` (UI only) | Build domain/data/bloc; wire `TeamChatScreen` |
| Tasks | `features/task_management/**` | Board + detail; status field |
| Shell | `main_screen.dart` | Retarget tabs to Chats / Tasks / Profile |
| DI | `main.dart` | Register `ChatRepository` / `ChatBloc`; env secrets |

## Appendix B — Sample ChatBloc events (implementation hint)

```dart
sealed class ChatEvent {}
class ChatStarted extends ChatEvent {
  ChatStarted({required this.workspaceId, required this.teamId});
  final String workspaceId;
  final String teamId;
}
class ChatSendText extends ChatEvent {
  ChatSendText(this.text);
  final String text;
}
class ChatRetry extends ChatEvent {
  ChatRetry(this.localId);
  final String localId;
}
```

Keep it this small until text works.
