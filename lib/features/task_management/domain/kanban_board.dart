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

/// Groups tasks into the current status columns and applies the same
/// move rules as [TaskStatusWorkflow].
///
/// Manual path: Created → Started or In Progress → Completed.
/// GitHub path: a linked pull request moves the task to In Progress, and a
/// merge moves it to Closed. The board does not set Closed by drag.
class KanbanBoard {
  KanbanBoard._();

  static const List<TaskStatus> columns = [
    TaskStatus.created,
    TaskStatus.started,
    TaskStatus.inProgress,
    TaskStatus.completed,
    TaskStatus.closed,
  ];

  static String columnLabel(TaskStatus status) {
    return TaskStatusWorkflow.label(status);
  }

  static Map<TaskStatus, List<TasksEntity>> group(List<TasksEntity> tasks) {
    final grouped = <TaskStatus, List<TasksEntity>>{
      for (final status in columns) status: <TasksEntity>[],
    };
    for (final task in tasks) {
      grouped[task.status]?.add(task);
    }
    return grouped;
  }

  static KanbanMoveResult evaluateMove({
    required TasksEntity task,
    required TaskStatus target,
  }) {
    if (task.status == target) {
      return KanbanMoveResult.ignored();
    }
    if (target == TaskStatus.closed) {
      return KanbanMoveResult.rejected(
        'Closed is set when the linked pull request is merged.',
      );
    }
    if (!TaskStatusWorkflow.canTransition(task.status, target)) {
      return KanbanMoveResult.rejected(
        'Cannot move from ${columnLabel(task.status)} to ${columnLabel(target)}.',
      );
    }
    return KanbanMoveResult.allowed();
  }
}
