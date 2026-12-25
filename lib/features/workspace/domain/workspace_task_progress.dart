import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';

/// Workspace-wide task completion metrics derived from live task statuses.
///
/// See [docs/workspace_progress.md] for the formula and UI behavior.
class WorkspaceTaskProgress {
  final int totalCount;
  final int doneCount;
  final int inReviewCount;
  final int inProgressCount;
  final int todoCount;
  final double ratio;
  final double inReviewWeight;

  const WorkspaceTaskProgress({
    required this.totalCount,
    required this.doneCount,
    required this.inReviewCount,
    required this.inProgressCount,
    required this.todoCount,
    required this.ratio,
    required this.inReviewWeight,
  });

  bool get hasTasks => totalCount > 0;

  int get percentDisplay => hasTasks ? (ratio.clamp(0, 1) * 100).round() : 0;

  String get summaryLabel =>
      hasTasks ? '$doneCount of $totalCount tasks done' : 'No tasks yet';

  String get weightedDetailLabel => hasTasks
      ? 'Includes ${(inReviewWeight * 100).round()}% credit for started or in-progress tasks'
      : 'Add tasks to track workspace progress';
}

/// Pure calculator for [WorkspaceTaskProgress].
class WorkspaceTaskProgressCalculator {
  WorkspaceTaskProgressCalculator._();

  static const double defaultInReviewWeight = 0.5;

  static WorkspaceTaskProgress fromTasks(
    List<TasksEntity> tasks, {
    double inReviewWeight = defaultInReviewWeight,
  }) {
    if (tasks.isEmpty) {
      return WorkspaceTaskProgress(
        totalCount: 0,
        doneCount: 0,
        inReviewCount: 0,
        inProgressCount: 0,
        todoCount: 0,
        ratio: 0,
        inReviewWeight: inReviewWeight,
      );
    }

    var done = 0;
    var active = 0;
    var inProgress = 0;
    var todo = 0;

    for (final task in tasks) {
      switch (task.status) {
        case TaskStatus.completed:
        case TaskStatus.closed:
          done++;
        case TaskStatus.started:
          active++;
        case TaskStatus.inProgress:
          inProgress++;
          active++;
        case TaskStatus.created:
          todo++;
      }
    }

    final total = tasks.length;
    final weighted = (done + (inReviewWeight * active)) / total;
    final ratio = weighted.clamp(0.0, 1.0);

    return WorkspaceTaskProgress(
      totalCount: total,
      doneCount: done,
      inReviewCount: active,
      inProgressCount: inProgress,
      todoCount: todo,
      ratio: ratio,
      inReviewWeight: inReviewWeight,
    );
  }
}
