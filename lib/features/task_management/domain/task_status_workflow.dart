import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';

/// Pure-Dart workflow rules for DevHub task status (Firestore `state` field).
class TaskStatusWorkflow {
  TaskStatusWorkflow._();

  static const Map<TaskStatus, Set<TaskStatus>> _allowed = {
    TaskStatus.todo: {TaskStatus.inProgress},
    TaskStatus.inProgress: {
      TaskStatus.inReview,
      TaskStatus.done,
      TaskStatus.todo,
    },
    TaskStatus.inReview: {TaskStatus.done, TaskStatus.inProgress},
    TaskStatus.done: {TaskStatus.inProgress},
  };

  static bool canTransition(TaskStatus from, TaskStatus to) {
    if (from == to) return false;
    return _allowed[from]?.contains(to) ?? false;
  }

  static List<TaskStatus> availableTransitions(TaskStatus from) {
    final targets = _allowed[from];
    if (targets == null) return const [];
    return TaskStatus.values.where(targets.contains).toList(growable: false);
  }

  static TaskStatus? primaryTransition(TaskStatus from) {
    return switch (from) {
      TaskStatus.todo => TaskStatus.inProgress,
      TaskStatus.inProgress => TaskStatus.inReview,
      TaskStatus.inReview => TaskStatus.done,
      TaskStatus.done => TaskStatus.inProgress,
    };
  }

  static String actionLabel(TaskStatus from, TaskStatus to) {
    return switch ((from, to)) {
      (TaskStatus.todo, TaskStatus.inProgress) => 'Start work',
      (TaskStatus.inProgress, TaskStatus.inReview) => 'Submit for review',
      (TaskStatus.inProgress, TaskStatus.done) => 'Mark done',
      (TaskStatus.inReview, TaskStatus.done) => 'Mark done',
      (TaskStatus.inReview, TaskStatus.inProgress) => 'Back to in progress',
      (TaskStatus.inProgress, TaskStatus.todo) => 'Move to To Do',
      (TaskStatus.done, TaskStatus.inProgress) => 'Reopen',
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
      (TaskStatus.todo, TaskStatus.inProgress) => '$actor started $title',
      (_, TaskStatus.inReview) => '$actor submitted $title for review',
      (_, TaskStatus.done) => '$actor completed $title',
      (TaskStatus.done, _) => '$actor reopened $title',
      (_, TaskStatus.todo) => '$actor moved $title to To Do',
      (TaskStatus.inReview, TaskStatus.inProgress) =>
        '$actor moved $title back to In Progress',
      _ => '$actor updated $title',
    };
  }

  static String activityMessage(TaskStatus from, TaskStatus to) {
    return switch ((from, to)) {
      (TaskStatus.todo, TaskStatus.inProgress) => 'started work on this task',
      (_, TaskStatus.inReview) => 'submitted this task for review',
      (_, TaskStatus.done) => 'marked this task as complete',
      (TaskStatus.done, _) => 'reopened this task',
      (_, TaskStatus.todo) => 'moved this task to To Do',
      (TaskStatus.inReview, TaskStatus.inProgress) =>
        'moved this task back to In Progress',
      _ => 'updated task status',
    };
  }

  static String firestoreStateFor(TaskStatus status) {
    return switch (status) {
      TaskStatus.todo => 'open',
      TaskStatus.inProgress => 'in_progress',
      TaskStatus.inReview => 'in_review',
      TaskStatus.done => 'closed',
    };
  }

  static TaskStatus fromFirestoreState(String state) {
    return switch (state) {
      'closed' => TaskStatus.done,
      'in_progress' => TaskStatus.inProgress,
      'in_review' => TaskStatus.inReview,
      _ => TaskStatus.todo,
    };
  }

  /// GitHub Issues only accept `open` / `closed`; intermediate workflow
  /// states stay on Firestore only.
  static bool shouldSyncStatusToGitHub({
    required String? previousFirestoreState,
    required String newFirestoreState,
  }) {
    if (newFirestoreState == 'closed') return true;
    return (previousFirestoreState == 'closed') && newFirestoreState != 'closed';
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
    final reopening =
        task.status == TaskStatus.done && targetStatus != TaskStatus.done;

    return UpdateIssueParams(
      issueId: task.id,
      owner: owner,
      repo: repo,
      workspaceId: workspaceId,
      teamId: teamId,
      state: state,
      stateReason: targetStatus == TaskStatus.done
          ? 'completed'
          : (reopening ? 'reopened' : null),
      actorLogin: actorLogin,
      actorUid: actorUid,
      actorDisplayName: actorDisplayName,
    );
  }
}