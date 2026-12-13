# Workspace task progress

The workspace hub shows **task progress** across every team in the workspace. Milestone progress (GitHub milestone open/closed counts) is shown separately in the milestone strip when an active milestone exists.

## Formula

Let:

- `done` = tasks in **Done** (`closed` in Firestore)
- `review` = tasks in **In review** (`in_review`)
- `total` = all tasks loaded for the workspace’s teams

If `total == 0`, progress is **empty**: ratio `0`, UI copy **“No tasks yet”**, and no percentage bar fill.

Otherwise:

```text
weighted = done + (w × review)
ratio = clamp(weighted / total, 0, 1)
percent = round(ratio × 100)
```

Default **`w = 0.5`** (half credit for in-review). In-progress and to-do tasks contribute `0` to the weighted numerator but still count toward `total`.

## Display

- Primary label: **`{done} of {total} tasks done`**
- Secondary hint when tasks exist: notes that in-review counts at 50% toward the bar
- Overall progress card and overview widgets use the same `WorkspaceTaskProgressCalculator` (Riverpod `workspaceTaskProgressProvider`)

## Data source

Progress is computed from in-memory task lists per team (`tasksProvider`), loaded when the hub opens. It updates when task status changes or lists refresh.