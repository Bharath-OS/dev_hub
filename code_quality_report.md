# DevHub Code Quality Report

**Project:** DevHub (Flutter Clean Architecture)  
**Path:** `D:\MyProjectFiles\dev_hub`  
**Analysis date:** November 14, 2026  
**Scope:** Clean Architecture, SOLID, feature-folder uniformity, layer leaks, dead/placeholder code, state-management consistency  
**Reference docs:** `README.md`, `coding_rules.md` (project root)

---

## 1. Executive Quality Score / Summary

| Dimension | Score (/10) | Notes |
|-----------|-------------|--------|
| Clean Architecture adherence | **5.5** | Feature layers exist; domain purity broken in milestone/task/workspace/profile/shared |
| SOLID | **5.0** | DIP/SRP/LSP/ISP issues concentrated in domain↔data coupling and fat composition root |
| Feature-folder uniformity | **4.0** | Nine features; only `auth` is a clean reference; naming/layout drift is widespread |
| Layer isolation (presentation) | **8.0** | Presentation generally does **not** call Firebase/Dio directly — strong positive |
| Completeness (stubs / placeholders) | **4.5** | `UnimplementedError` use cases/storage; hardcoded progress; main_screen “Coming soon” |
| State-management consistency | **5.5** | BLoC dominant; Riverpod for tasks/milestones; GetX unused despite README |
| **Overall** | **5.5 / 10** | Solid skeleton and good presentation hygiene; structural drift and domain leaks block a “clean” rating |

**Verdict:** DevHub has a recognizable Clean Architecture skeleton (feature-first layers, use cases, `Either`/`fpdart`, shared infra) and notably clean presentation boundaries. Quality is held back by **domain purity violations** (data models and `image_picker` leaking into domain), **non-uniform feature folders**, a **fat `main.dart` composition root**, **incomplete / stub APIs**, and **README drift** (global layers + GetX nav that do not match the tree).

---

## 2. Architecture Overview — Actual Structure vs README

### 2.1 README claim

`README.md` describes:

1. **Global three-layer tree** implied by the architecture diagram (Presentation → Domain → Data as app-wide layers).
2. **State management matrix:**
   - Chat & Messaging → **BLoC**
   - Task Management → **Riverpod**
   - Navigation & UI State → **GetX**
3. Domain as **pure Dart** (no Flutter); presentation with no Firebase/GitHub knowledge; data implements domain interfaces.

### 2.2 Actual layout

```
lib/
├── main.dart                          # ~473 lines — DI / composition root + MaterialApp
├── main_screen.dart                   # Shell nav; DMs/Calls placeholders
├── core/                              # constants, errors, params, routes, secrets, usecases, utils
├── shared/                            # cross-cutting data/domain/presentation (image picker, storage, etc.)
└── features/
    ├── auth/
    ├── chat/
    ├── media/
    ├── membership/
    ├── milestone/
    ├── profile/
    ├── task_management/
    ├── teams_management/
    └── workspace/
```

**Actual pattern:** **feature-first Clean Architecture** (`lib/features/{feature}/{data|domain|presentation}`), plus `lib/core` and `lib/shared` — **not** the global `lib/data|domain|presentation` layout the README diagram suggests.

### 2.3 Supporting project rules

`coding_rules.md` at the project root defines AI/human coding rules (systematic approach, limited file scope, presentation/UI structure: widget split, design-system reuse, etc.). Architecture work should stay aligned with those rules when remediating (small scoped fixes; reuse core design system; avoid drive-by refactors).

### 2.4 Dependency direction — intended vs observed

| Rule | Intended | Observed |
|------|----------|----------|
| Presentation → Domain ← Data | Yes | Mostly true for presentation → use cases |
| Domain pure Dart | Yes | **Violated** — data models + Flutter/`image_picker` in domain |
| Repository interfaces in domain, impls in data | Yes | Generally true; some interfaces return **data models** |
| Presentation no Firebase/Dio | Yes | **Largely held** — positive |
| Feature isolation | Preferred | **Weak** — `workspace_repository_impl` imports other features’ datasources |

### 2.5 Routing / app shell mismatch

| Claim / artifact | Reality |
|------------------|---------|
| `lib/core/routes/app_routes.dart` defines `GoRouter routes` | **Unused** as app entry; `lib/main.dart` builds `MaterialApp` (~line 466) |
| README: GetX for navigation & UI state | **`package:get` has 0 imports** in `lib/`; dep appears unused |
| Chat BLoC / Tasks Riverpod | Matches practice (with BLoC also used widely beyond chat) |

---

## 3. Per-Feature Folder Structure Comparison (Uniformity)

**Reference convention (recommended):** treat **`auth`** as the gold standard:

```
feature/
├── data/
│   ├── datasource/   (local|remote)
│   ├── models/
│   └── repository/
├── domain/
│   ├── entities/
│   ├── repository/
│   └── usecases/
└── presentation/
    ├── bloc/
    ├── pages/
    └── widgets/
```

| Feature | data | domain | presentation | Extra / divergent paths | Missing / naming issues | Uniformity |
|---------|------|--------|--------------|-------------------------|-------------------------|------------|
| **auth** | `data/datasource/{local,remote}`, `data/models`, `data/repository` | `domain/entities`, `repository`, `usecases/{auth,org}_usecases` | `presentation/{bloc,pages,widgets}` | — | — | **Best** |
| **chat** | `data/{datasource,models,repository}` | `domain/{entity,repository,usecases}` | `presentation/{bloc,mappers}` | **`chat/`** UI folder at feature root; **`params/`** at feature root | No `presentation/pages`; UI lives under `lib/features/chat/chat/` | Poor |
| **media** | `data/{datasources,models,repository,utils}` | `domain/{entity,repository,usecases}` | `presentation/{bloc,utils,widgets}` | **`screens/`** outside presentation; **`params/`** at root | Screens not under `presentation/` | Fair–Poor |
| **membership** | `data/data source/remote` (space!), `data/model`, `data/repository` | `domain/{entity,repository,usecases}` | `presentation/member invitation/...` | **Root `bloc/`**; root **`params/`** | Folder name `data source` (space); `model` singular; bloc not under presentation | Poor |
| **milestone** | `data/{datasource,models,repository}` | `domain/{entity,repository,usecases}` | `presentation/` + widgets | **Root `bloc/`**, **`providers/`**, root **`params/`** | Domain returns `MilestoneModel` (data type) | Fair |
| **profile** | `data/{datasource,model,repository}` | `domain/entitiy` (**typo**), `params`, `repository`, **`usecase`** (singular) | `presentation/widgets` | **Root `bloc/`** | Typo `entitiy`; singular `usecase`/`model` | Poor |
| **task_management** | `data/{datasource,models,repository}` | `domain/{entity,repository,usecases}` | `presentation/` | **`providers/`**, root **`params/`** | Domain returns `IssueModel` (data type) | Fair |
| **teams_management** | `data/{datasource,model,repository}` | `domain/{entity,repository,usecases}` | `presentation/{pages,widgets}` | **Root `bloc/`**, root **`params/`** | Interface named `teams_repository_interface.dart`; `model` singular | Fair |
| **workspace** | `data/Datasource` (**capital D**), `data/model`, `data/repository` | `domain/{entity,repository,usecases}` | `presentation/{pages,providers,widgets}` | **Root `bloc/`** | Capitalized `Datasource`; entity carries `XFile` | Fair–Poor |
| **shared** | `data/{datasources/{local,remote},models,repository}` | `domain/{repository,usecase}` | `presentation/{bloc,widgets}` | Cross-cutting by design | Domain imports `image_picker` | N/A (shared) |
| **core** | — | — | — | `constants`, `errors`, `params`, `routes`, `secrets`, `usecases`, `utils` | Not a feature; holds `AccessControl`, unused GoRouter | N/A |

### Naming drift summary (same concept, many spellings)

| Concept | Variants found |
|---------|----------------|
| Entity folder | `entities` (auth) vs `entity` (most) vs `entitiy` (profile typo) |
| Model folder | `models` vs `model` |
| Datasource folder | `datasource` / `datasources` / `Datasource` / `data source` |
| Use case folder | `usecases` vs `usecase` |
| BLoC location | `presentation/bloc` (auth, chat, media) vs feature-root `bloc/` (membership, milestone, profile, teams, workspace) |
| Params | Often feature-root `params/` instead of `domain/params` or `core/params` |

---

## 4. SOLID Violations by Principle

Severity: **Critical** > **High** > **Medium** > **Low**

### 4.1 Single Responsibility Principle (SRP)

| Severity | Location | Issue |
|----------|----------|-------|
| **High** | `lib/main.dart` (~473 lines) | Fat composition root: Firebase/Supabase/wiring, provider overrides, BLoC creation, `MaterialApp` — many reasons to change |
| **High** | `lib/features/workspace/data/repository/workspace_repository_impl.dart` | Imports membership + teams datasources/models (`membership_firestore_datasource`, `membership_github_datasource_impl`, `teams_github_datasource`, `teams_remote_data_source_impl`, `member_model`) — workspace impl orchestrates other features’ data concerns |
| **Medium** | `lib/features/workspace/data/repository/workspace_repository_impl.dart` | Also imports `package:flutter/cupertino.dart` in a data-layer repository (UI framework concern in data) |
| **Medium** | Feature root `bloc/` + `presentation/` split inconsistently | State orchestration location unclear; harder for agents/`coding_rules.md` to place new code correctly |
| **Low** | `lib/main_screen.dart` | Shell mixes nav chrome with placeholder destinations (DMs/Calls “Coming soon”) |

### 4.2 Open/Closed Principle (OCP)

| Severity | Location | Issue |
|----------|----------|-------|
| **Medium** | `lib/core/utils/access_control.dart` | Permission surface extended by editing a closed helper class; missing task-status helpers forces call sites to invent ad-hoc checks (`isOrgMember` for FAB) instead of extending a stable policy API |
| **Low** | Hardcoded progress defaults in workspace widgets | UI not open to real progress providers without editing defaults / call sites |

### 4.3 Liskov Substitution Principle (LSP)

| Severity | Location | Issue |
|----------|----------|-------|
| **High** | `lib/shared/data/datasources/remote/supabase_storage_data_source.dart` — `getImage` | Throws `UnimplementedError()` — not a safe substitute for a storage contract callers may rely on |
| **High** | `lib/features/membership/domain/usecases/add_repo_collaborator_usecase.dart` | `UnimplementedError()` — use-case contract not substitutable for a working collaborator flow |
| **Medium** | Riverpod “must override” providers throwing `UnimplementedError` | e.g. `lib/features/task_management/providers/tasks_provider.dart`, `lib/features/milestone/providers/milestones_provider.dart`, `lib/features/workspace/presentation/providers/workspace_card_stats_provider.dart` — intentional DI stubs; still fail hard if not overridden (document as pattern or use `Provider` without throw-at-read) |

### 4.4 Interface Segregation Principle (ISP)

| Severity | Location | Issue |
|----------|----------|-------|
| **High** | Domain repos returning **data models** | `lib/features/milestone/domain/repository/milestone_repository.dart` exposes `MilestoneModel`; `lib/features/task_management/domain/repository/issue_repository.dart` exposes `IssueModel` — domain clients forced to depend on data DTOs |
| **Medium** | `lib/core/utils/access_control.dart` | Exposes `canManageMilestones`, `canManageTeam` but **no** `canUpdateAssignedTask` / task-status helpers — task UI must use crude org-member checks (incomplete policy interface for the tasks feature) |
| **Medium** | `lib/features/teams_management/domain/repository/teams_repository_interface.dart` | Naming (`_interface` suffix) inconsistent with other features’ `*_repository.dart`; suggests interface bloat / unclear segregation vs impl |
| **Low** | Storage / media contracts including unimplemented `getImage` | Clients may depend on a fat storage API they cannot fully use |

### 4.5 Dependency Inversion Principle (DIP)

| Severity | Location | Issue |
|----------|----------|-------|
| **Critical** | `lib/features/milestone/domain/repository/milestone_repository.dart` | Domain depends on `MilestoneModel` (data layer type) |
| **Critical** | `lib/features/milestone/domain/usecases/milestone_usecases.dart` | Use cases typed to `MilestoneModel` |
| **Critical** | `lib/features/task_management/domain/repository/issue_repository.dart` | Domain depends on `IssueModel` |
| **Critical** | `lib/features/task_management/domain/usecases/issue_usecases.dart` | Use cases typed to `IssueModel` |
| **High** | `lib/features/workspace/domain/entity/workspace_entity.dart` | Imports `package:image_picker/image_picker.dart`; `WorkspaceParams` holds `XFile? avatarFile` |
| **High** | `lib/features/profile/domain/repository/user_profile_repository.dart` | Imports `image_picker` |
| **High** | `lib/features/profile/domain/usecase/update_personal_info_usecase.dart` | Imports `image_picker` |
| **High** | `lib/shared/domain/repository/shared_repository.dart` | Imports `image_picker` |
| **High** | `lib/shared/domain/usecase/select_profile_picture_use_case.dart` | Imports `image_picker` |
| **Medium** | `lib/features/teams_management/params/team_params.dart` | `XFile?` in params (Flutter plugin type at feature boundary) |
| **Medium** | `lib/features/auth/domain/usecases/auth_usecases/check_log_in_usecase.dart` | `CheckLogInUsecase` does **not** implement the shared `UseCase`/`Either` pattern used elsewhere — inconsistent abstraction |
| **Low** | Presentation/bloc files importing `image_picker` | Acceptable at UI edge if domain stays free of `XFile` (today domain is not free) |

---

## 5. Clean Architecture Violations by Layer

### 5.1 Domain layer (HIGH — purity broken)

| File | Violation |
|------|-----------|
| `lib/features/milestone/domain/repository/milestone_repository.dart` | Returns / accepts **data** `MilestoneModel` |
| `lib/features/milestone/domain/usecases/milestone_usecases.dart` | Use cases bound to `MilestoneModel` |
| `lib/features/task_management/domain/repository/issue_repository.dart` | Returns / accepts **data** `IssueModel` |
| `lib/features/task_management/domain/usecases/issue_usecases.dart` | Use cases bound to `IssueModel` |
| `lib/features/workspace/domain/entity/workspace_entity.dart` | Flutter plugin type `XFile` on `WorkspaceParams` |
| `lib/features/profile/domain/repository/user_profile_repository.dart` | `image_picker` dependency |
| `lib/features/profile/domain/usecase/update_personal_info_usecase.dart` | `image_picker` dependency |
| `lib/shared/domain/repository/shared_repository.dart` | `image_picker` dependency |
| `lib/shared/domain/usecase/select_profile_picture_use_case.dart` | `image_picker` dependency |
| `lib/features/auth/domain/usecases/auth_usecases/check_log_in_usecase.dart` | Does not follow `UseCase` + `Either` convention used project-wide |

**Cascade:** `lib/features/milestone/bloc/watch_milestones_bloc/watch_milestones_bloc.dart` consumes `List<MilestoneModel>` from domain streams — presentation/domain both coupled to data DTOs.

### 5.2 Data layer

| File | Violation |
|------|-----------|
| `lib/features/workspace/data/repository/workspace_repository_impl.dart` | Cross-feature datasource imports; Flutter `cupertino` import |
| `lib/shared/data/datasources/remote/supabase_storage_data_source.dart` | Stub `getImage` → `UnimplementedError` |
| `lib/features/membership/data/data source/...` | Path with space breaks uniformity and tooling assumptions |
| `lib/features/workspace/data/Datasource/...` | Capitalization inconsistency vs `datasource` elsewhere |

### 5.3 Presentation layer

| Assessment | Detail |
|------------|--------|
| **Positive** | Presentation generally **clean of Firebase/Dio** direct calls — matches README intent |
| **Structural** | UI outside `presentation/` in chat (`lib/features/chat/chat/`) and media (`lib/features/media/screens/`) |
| **Structural** | BLoC often at feature root instead of `presentation/bloc` |
| **Placeholder UX** | `lib/main_screen.dart` — DMs / Calls tabs with `'Coming soon'`; Tasks labeled in shell |
| **Hardcoded metrics** | See §7-adjacent list in §6 / placeholders section |

### 5.4 Application / composition

| File | Violation |
|------|-----------|
| `lib/main.dart` | Oversized wiring + `MaterialApp`; owns too much app lifecycle |
| `lib/core/routes/app_routes.dart` | `GoRouter` defined but unused by entrypoint |
| README GetX | Declared; **zero** `package:get` imports under `lib/` |

### 5.5 Access control / feature completeness (tasks)

| File | Issue |
|------|-------|
| `lib/core/utils/access_control.dart` | Has `canManageMilestones`, `canManageTeam`; **lacks** task-assignment / status update helpers |
| Task screens (e.g. team tasks FAB patterns) | Rely on coarse checks such as org-member role instead of a dedicated `canUpdateAssignedTask`-style API — incomplete ISP for the tasks feature |

---

## 6. Structural Inconsistencies (Extra Folders, Missing Layers)

### 6.1 Extra / misplaced folders

| Path | Problem |
|------|---------|
| `lib/features/chat/chat/` | Parallel UI tree outside `presentation/` |
| `lib/features/media/screens/` | Screens outside `presentation/` |
| `lib/features/{membership,milestone,profile,teams_management,workspace}/bloc/` | BLoC not under `presentation/bloc` |
| `lib/features/{chat,media,membership,milestone,task_management,teams_management}/params/` | Params at feature root (auth/profile keep params nearer domain) |
| `lib/features/milestone/providers/` + `lib/features/task_management/providers/` | Riverpod beside (not inside) presentation |
| `lib/features/workspace/presentation/providers/` | OK location, but inconsistent with milestone/task provider placement |

### 6.2 Missing / incomplete presentation structure

| Feature | Gap |
|---------|-----|
| chat | No `presentation/pages`; pages effectively under `chat/` |
| media | Screens live under `screens/`, not `presentation/pages` |
| membership | Presentation centered on `member invitation`; blocs at root |
| profile | Limited pages folder; typo breaks discoverability (`entitiy`) |

### 6.3 Dead / incomplete / placeholder code

| Severity | Path | Detail |
|----------|------|--------|
| **High** | `lib/features/membership/domain/usecases/add_repo_collaborator_usecase.dart` | `throw UnimplementedError()` |
| **High** | `lib/shared/data/datasources/remote/supabase_storage_data_source.dart` | `getImage` → `UnimplementedError()` |
| **Medium** | `lib/core/routes/app_routes.dart` | Unused GoRouter entry |
| **Medium** | GetX in `pubspec` / README | Unused in code |
| **Medium** | `lib/main_screen.dart` | DMs / Calls → `'Coming soon'` |
| **Low–Medium** | Provider stubs | `UnimplementedError('… not overridden')` in tasks/milestones/workspace stats providers — DI pattern, not product stubs, but brittle |

### 6.4 Hardcoded values (UI fidelity / honesty)

| Path | Hardcoded |
|------|-----------|
| `lib/features/workspace/presentation/widgets/workspace_card.dart` | Default `progress = 0.68` |
| `lib/features/workspace/presentation/widgets/workspace_details_widgets/workspace_overall_progress_card.dart` | Default `progress = 0.65` |
| `lib/features/workspace/presentation/widgets/workspace_details_widgets/workspace_milestone_card.dart` | Default `progress = 0.68` (and related defaults) |
| `lib/features/workspace/presentation/widgets/team_card.dart` | `const taskProgress = 0.0` |
| `lib/features/workspace/presentation/widgets/workspace_teams_grid.dart` | `const taskProgress = 0.0` |

These undercut trust in progress UI and conflict with real Riverpod workspace stats wiring where it exists.

---

## 7. Positive Patterns Worth Keeping

1. **Feature-first layers exist** for all nine features — migration path is normalization, not greenfield rewrite.
2. **`auth` as reference feature** — `presentation/bloc|pages|widgets`, `domain/entities|repository|usecases`, `data/datasource|models|repository` aligns with Clean Architecture and `coding_rules.md` placement intuition.
3. **Presentation isolation from Firebase/Dio** — UI talks to blocs/providers/use cases; keep this boundary sacred while fixing domain leaks.
4. **UseCase + `Either` via `fpdart`** — widely followed; treat `CheckLogInUsecase` as the exception to fix, not the rule.
5. **Shared infrastructure** — Firestore/Dio/GitHub-style shared services and storage abstractions under `lib/shared` / `lib/core` reduce duplication when feature repos stay thin.
6. **BLoC → use case wiring** — clear event/state patterns in auth, chat, media, membership, teams, workspace, profile, milestone watch.
7. **Riverpod task facade** — `task_management/providers` + milestone providers match README’s Riverpod-for-tasks intent (extend carefully; don’t mix more frameworks).
8. **Design system / core utils** — centralize UI tokens and `AccessControl` rather than scattering one-off role checks (once task helpers are added).
9. **`coding_rules.md`** — explicit agent rules for widget split and scoped edits; use when executing remediation so refactors stay surgical.

---

## 8. Prioritized Remediation Backlog

### P0 — Domain purity & DIP (do first)

1. **Replace data models in domain APIs with entities**
   - `milestone_repository.dart` / `milestone_usecases.dart` → `MilestoneEntity` (map in `milestone_repository_impl.dart`)
   - `issue_repository.dart` / `issue_usecases.dart` → issue/task entity (map in issue repository impl)
   - Update `watch_milestones_bloc` and any Riverpod consumers accordingly
2. **Remove `image_picker` / `XFile` from domain**
   - Introduce a domain-safe type (e.g. `LocalImagePath` / `AvatarBytes`) or pass `String path` / `Uint8List`
   - Touch: `workspace_entity.dart` (`WorkspaceParams`), profile repository/usecase, `shared` repository/usecase; keep `XFile` only in data/presentation adapters
3. **Implement or delete stubs**
   - `add_repo_collaborator_usecase.dart`
   - `SupabaseStorageDataSourceImpl.getImage`

### P1 — Module boundaries & composition

4. **Thin `workspace_repository_impl.dart`**
   - Depend on other features’ **domain repositories / use cases**, not their datasources/models
   - Remove Flutter imports from data repository
5. **Split `main.dart` composition root**
   - Extract DI modules (auth, workspace, chat, tasks, …), app widget, bootstrap
   - Either wire `app_routes.dart` GoRouter or remove dead router code
6. **Align `CheckLogInUsecase`** with `UseCase<T, Params>` + `Either<Failure, …>`

### P2 — Feature folder uniformity (use auth as template)

7. **Adopt one convention and migrate feature-by-feature:**
   - `presentation/bloc` (move root `bloc/` folders)
   - `domain/entities` (fix `entitiy` → `entities`; standardize singular `entity` → plural or keep plural only)
   - `data/models`, `data/datasources` (rename `data source`, `Datasource`, singular `model`)
   - `domain/usecases` (fix profile `usecase`)
   - Move `chat/chat/*` → `chat/presentation/...`; `media/screens/*` → `media/presentation/pages|screens`
   - Standardize `params/` under `domain/params` or feature `presentation` as decided once
8. **Rename** `teams_repository_interface.dart` → `teams_repository.dart` for consistency

### P3 — State management honesty & RBAC completeness

9. **Resolve GetX**
   - Remove from README + `pubspec` **or** actually use for nav/UI state as documented — current state is dead dependency + doc lie
10. **Document real matrix**
    - BLoC: auth, chat, media, membership, teams, workspace, profile, milestones watch
    - Riverpod: tasks, milestones providers, workspace card stats
    - Navigation: MaterialApp / custom nav (not GetX)
11. **Extend `AccessControl`**
    - Add `canUpdateAssignedTask` / status-transition helpers
    - Replace crude `isOrgMember` FAB gates on team tasks screens

### P4 — Placeholders & UI truthfulness

12. Replace hardcoded progress (`0.68`, `0.65`, `0.0`) with real stats providers or explicit “unknown” UI
13. Replace or gate `main_screen.dart` DMs/Calls “Coming soon” behind feature flags / roadmap UI
14. Audit remaining `UnimplementedError` provider messages — ensure all are overridden at app root (or fail at compile/time with clearer DI)

### Suggested migration order (risk-aware)

```
Domain entity APIs (milestone + issues)
  → image_picker out of domain
  → implement/remove stubs
  → workspace repo boundary
  → main.dart / routing cleanup
  → folder renames (one feature per PR; start with profile typo + membership "data source")
  → README/GetX/AccessControl/progress placeholders
```

Each PR should stay within `coding_rules.md` scope rules (small, single-concern, `flutter analyze` after).

---

## Appendix A — State Management Reality vs README

| Module | README | Actual |
|--------|--------|--------|
| Chat & messaging | BLoC | BLoC (`chat/presentation/bloc`, related media blocs) |
| Task management | Riverpod | Riverpod (`task_management/providers`) |
| Navigation & UI state | GetX | **Not used** — `MaterialApp` in `main.dart`, custom nav (`main_screen.dart`, `shared/.../custom_nav_bar.dart`) |
| Auth | (unspecified) | BLoC |
| Membership / teams / workspace / profile | (unspecified) | BLoC (often feature-root `bloc/`) |
| Milestones | (unspecified) | BLoC watch + Riverpod providers |
| Workspace stats | (unspecified) | Riverpod under `workspace/presentation/providers` |

---

## Appendix B — Quick Path Index of Highest-Impact Files

| Priority | Path |
|----------|------|
| P0 | `lib/features/milestone/domain/repository/milestone_repository.dart` |
| P0 | `lib/features/milestone/domain/usecases/milestone_usecases.dart` |
| P0 | `lib/features/task_management/domain/repository/issue_repository.dart` |
| P0 | `lib/features/task_management/domain/usecases/issue_usecases.dart` |
| P0 | `lib/features/workspace/domain/entity/workspace_entity.dart` |
| P0 | `lib/features/profile/domain/repository/user_profile_repository.dart` |
| P0 | `lib/shared/domain/repository/shared_repository.dart` |
| P0 | `lib/features/membership/domain/usecases/add_repo_collaborator_usecase.dart` |
| P0 | `lib/shared/data/datasources/remote/supabase_storage_data_source.dart` |
| P1 | `lib/features/workspace/data/repository/workspace_repository_impl.dart` |
| P1 | `lib/main.dart` |
| P1 | `lib/core/routes/app_routes.dart` |
| P2 | `lib/features/profile/domain/entitiy/` (typo) |
| P2 | `lib/features/membership/data/data source/` |
| P2 | `lib/features/workspace/data/Datasource/` |
| P3 | `lib/core/utils/access_control.dart` |
| P4 | `lib/features/workspace/presentation/widgets/workspace_card.dart` |
| P4 | `lib/main_screen.dart` |

---

*End of report — generated for DevHub code quality review, November 14, 2026.*
