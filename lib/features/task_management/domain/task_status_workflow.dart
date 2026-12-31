import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';

/// Pure-Dart workflow rules for DevHub task status (Firestore `state` field).
///
/// Manual path: Created → Started or In Progress → Completed.
/// GitHub path: a linked pull request moves the task to In Progress, and a
/// merge or issue close moves it to Completed. Legacy Firestore `closed`
/// values are still read and treated like Completed in the UI.
class TaskStatusWorkflow {
  TaskStatusWorkflow._();

  static const Map<TaskStatus, Set<TaskStatus>> _allowed = {
    TaskStatus.created: {TaskStatus.started, TaskStatus.inProgress},
    TaskStatus.started: {
      TaskStatus.inProgress,
      TaskStatus.completed,
      TaskStatus.created,
    },
    TaskStatus.inProgress: {
      TaskStatus.completed,
      TaskStatus.started,
      TaskStatus.created,
    },
    TaskStatus.completed: {TaskStatus.started},
    // Legacy Closed reopens the same way as Completed.
    TaskStatus.closed: {TaskStatus.started},
  };

  static bool isFinished(TaskStatus status) {
    return status == TaskStatus.completed || status == TaskStatus.closed;
  }

  static bool isTerminalFirestoreState(String? state) {
    return state == 'completed' || state == 'closed';
  }

  static bool canTransition(TaskStatus from, TaskStatus to) {
    if (from == to) return false;
    return _allowed[from]?.contains(to) ?? false;
  }

  /// Shown when Mark completed is unavailable because the linked PR is open.
  static const openPullRequestCompletionNote =
      'Close or merge the linked PR to mark this task as complete.';

  /// A task with an open linked pull request cannot be completed by hand.
  /// Merged and closed pull requests do not block completion.
  static bool completionBlockedByOpenPullRequest(TasksEntity task) {
    return task.linkedPr?.isOpen ?? false;
  }

  static List<TaskStatus> availableTransitions(TaskStatus from) {
    final targets = _allowed[from];
    if (targets == null) return const [];
    return TaskStatus.values.where(targets.contains).toList(growable: false);
  }

  static TaskStatus? primaryTransition(TaskStatus from) {
    return switch (from) {
      TaskStatus.created => TaskStatus.started,
      TaskStatus.started => TaskStatus.completed,
      TaskStatus.inProgress => TaskStatus.completed,
      TaskStatus.completed => TaskStatus.started,
      TaskStatus.closed => TaskStatus.started,
    };
  }

  /// UI label — legacy Closed displays as Completed (no Closed section).
  static String label(TaskStatus status) {
    return switch (status) {
      TaskStatus.created => 'Created',
      TaskStatus.started => 'Started',
      TaskStatus.inProgress => 'In Progress',
      TaskStatus.completed => 'Completed',
      TaskStatus.closed => 'Completed',
    };
  }

  static String actionLabel(TaskStatus from, TaskStatus to) {
    return switch ((from, to)) {
      (TaskStatus.created, TaskStatus.started) => 'Start work',
      (TaskStatus.created, TaskStatus.inProgress) => 'Mark in progress',
      (TaskStatus.started, TaskStatus.inProgress) => 'Mark in progress',
      (TaskStatus.started, TaskStatus.completed) => 'Mark completed',
      (TaskStatus.inProgress, TaskStatus.completed) => 'Mark completed',
      (TaskStatus.started, TaskStatus.created) => 'Move to Created',
      (TaskStatus.inProgress, TaskStatus.created) => 'Move to Created',
      (TaskStatus.inProgress, TaskStatus.started) => 'Mark started',
      (TaskStatus.completed, TaskStatus.started) => 'Reopen',
      (TaskStatus.closed, TaskStatus.started) => 'Reopen',
      _ => 'Update status',
    };
  }

  /// Team chat one-liner for a manual status transition.
  static String teamChatStatusMessage({
    required String actorName,
    required String taskTitle,
    required TaskStatus from,
    required TaskStatus to,
  }) {
    final title = taskTitle.trim().isEmpty ? 'a task' : taskTitle.trim();
    final actor = actorName.trim().isEmpty ? 'Someone' : actorName.trim();
    return switch ((from, to)) {
      (TaskStatus.created, TaskStatus.started) => '$actor started $title',
      (_, TaskStatus.inProgress) => '$actor marked $title in progress',
      (_, TaskStatus.completed) => '$actor completed $title',
      (TaskStatus.completed, _) => '$actor reopened $title',
      (TaskStatus.closed, _) => '$actor reopened $title',
      (_, TaskStatus.created) => '$actor moved $title to Created',
      (_, TaskStatus.started) => '$actor marked $title started',
      _ => '$actor updated $title',
    };
  }

  static String activityMessage(TaskStatus from, TaskStatus to) {
    return switch ((from, to)) {
      (TaskStatus.created, TaskStatus.started) => 'started work on this task',
      (_, TaskStatus.inProgress) => 'marked this task in progress',
      (_, TaskStatus.completed) => 'marked this task as complete',
      (TaskStatus.completed, _) => 'reopened this task',
      (TaskStatus.closed, _) => 'reopened this task',
      (_, TaskStatus.created) => 'moved this task to Created',
      (_, TaskStatus.started) => 'marked this task as started',
      _ => 'updated task status',
    };
  }

  static String firestoreStateFor(TaskStatus status) {
    return switch (status) {
      TaskStatus.created => 'created',
      TaskStatus.started => 'started',
      TaskStatus.inProgress => 'in_progress',
      TaskStatus.completed => 'completed',
      TaskStatus.closed => 'closed',
    };
  }

  /// Accepts the current states and the older `open` / `in_review` values.
  static TaskStatus fromFirestoreState(String state) {
    return switch (state) {
      'closed' => TaskStatus.closed,
      'completed' => TaskStatus.completed,
      'in_progress' => TaskStatus.inProgress,
      'started' => TaskStatus.started,
      'in_review' => TaskStatus.inProgress,
      _ => TaskStatus.created,
    };
  }

  /// GitHub Issues only accept `open` / `closed`.
  static String? githubIssueStateFor(String? firestoreState) {
    if (firestoreState == null) return null;
    if (isTerminalFirestoreState(firestoreState)) return 'closed';
    return 'open';
  }

  /// GitHub Issues only accept `open` / `closed`; intermediate workflow
  /// states stay on Firestore only.
  static bool shouldSyncStatusToGitHub({
    required String? previousFirestoreState,
    required String newFirestoreState,
  }) {
    if (isTerminalFirestoreState(newFirestoreState)) return true;
    return isTerminalFirestoreState(previousFirestoreState) &&
        !isTerminalFirestoreState(newFirestoreState);
  }

  static UpdateIssueParams buildUpdateParams({
    required TasksEntity task,
    required TaskStatus targetStatus,
    required String owner,
    required String repo,
    required String workspaceId,
    required String teamId,
    String? actorLogin,
    String? actorUid,
    String? actorDisplayName,
  }) {
    final state = firestoreStateFor(targetStatus);
    final reopening = isFinished(task.status) && !isFinished(targetStatus);

    return UpdateIssueParams(
      issueId: task.id,
      owner: owner,
      repo: repo,
      workspaceId: workspaceId,
      teamId: teamId,
      state: state,
      stateReason: isFinished(targetStatus)
          ? 'completed'
          : (reopening ? 'reopened' : null),
      actorLogin: actorLogin,
      actorUid: actorUid,
      actorDisplayName: actorDisplayName,
    );
  }
}
