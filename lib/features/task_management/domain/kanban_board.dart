import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';

/// Result of trying to move a task to another Kanban column.
class KanbanMoveResult {
  final bool isAllowed;
  final bool ignored;
  final String message;

  const KanbanMoveResult._({
    required this.isAllowed,
    required this.ignored,
    required this.message,
  });

  factory KanbanMoveResult.allowed() {
    return const KanbanMoveResult._(
      isAllowed: true,
      ignored: false,
      message: '',
    );
  }

  factory KanbanMoveResult.ignored() {
    return const KanbanMoveResult._(
      isAllowed: false,
      ignored: true,
      message: '',
    );
  }

  factory KanbanMoveResult.rejected(String message) {
    return KanbanMoveResult._(
      isAllowed: false,
      ignored: false,
      message: message,
    );
  }
}

/// Groups tasks into Kanban columns and applies the same move rules as
/// [TaskStatusWorkflow].
///
/// Manual path: Created → Started or In Progress → Completed.
/// Legacy Firestore `closed` values display in the Completed column. The board
/// never offers Closed as a drag target.
class KanbanBoard {
  KanbanBoard._();

  static const List<TaskStatus> columns = [
    TaskStatus.created,
    TaskStatus.started,
    TaskStatus.inProgress,
    TaskStatus.completed,
  ];

  /// Maps a stored status onto the column that should show it.
  ///
  /// Legacy `closed` docs share the Completed column so filter chips, counts,
  /// and the board stay aligned.
  static TaskStatus columnFor(TaskStatus status) {
    return status == TaskStatus.closed ? TaskStatus.completed : status;
  }

  static String columnLabel(TaskStatus status) {
    return TaskStatusWorkflow.label(columnFor(status));
  }

  static Map<TaskStatus, List<TasksEntity>> group(List<TasksEntity> tasks) {
    final grouped = <TaskStatus, List<TasksEntity>>{
      for (final status in columns) status: <TasksEntity>[],
    };
    for (final task in tasks) {
      final column = columnFor(task.status);
      grouped[column]?.add(task);
    }
    return grouped;
  }

  static KanbanMoveResult evaluateMove({
    required TasksEntity task,
    required TaskStatus target,
  }) {
    if (target == TaskStatus.closed) {
      return KanbanMoveResult.rejected('Use Completed instead of Closed.');
    }
    if (columnFor(task.status) == columnFor(target) && task.status != target) {
      // Legacy Closed already displays as Completed — treat as no-op.
      return KanbanMoveResult.ignored();
    }
    if (task.status == target) {
      return KanbanMoveResult.ignored();
    }
    if (!TaskStatusWorkflow.canTransition(task.status, target)) {
      return KanbanMoveResult.rejected(
        'Cannot move from ${columnLabel(task.status)} to ${columnLabel(target)}.',
      );
    }
    if (target == TaskStatus.completed &&
        TaskStatusWorkflow.completionBlockedByOpenPullRequest(task)) {
      return KanbanMoveResult.rejected(
        TaskStatusWorkflow.openPullRequestCompletionNote,
      );
    }
    return KanbanMoveResult.allowed();
  }
}
