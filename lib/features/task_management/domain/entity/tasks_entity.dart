import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';

enum TaskPriority {
  critical,
  high,
  medium,
  low,
}

enum TaskStatus {
  todo,
  inProgress,
  inReview,
  done,
}

/// Denormalized GitHub PR snapshot stored on the task document.
class TaskLinkedPr {
  final int number;
  final String htmlUrl;
  final String title;
  final String state;
  final bool merged;
  final String authorLogin;
  final DateTime? updatedAt;

  const TaskLinkedPr({
    required this.number,
    required this.htmlUrl,
    required this.title,
    required this.state,
    required this.merged,
    required this.authorLogin,
    this.updatedAt,
  });

  bool get isOpen => state == 'open' && !merged;
}

class TasksEntity {
  final String id;
  final String title;
  final String description;
  final List<MemberEntity> assignees;
  final TaskPriority priority;
  final String? milestone;
  final String? milestoneId;
  final String workspaceId;
  final int teamId;
  final TaskStatus status;
  final DateTime createdAt;
  final DateTime? dueDate;
  final String? htmlUrl;
  final TaskLinkedPr? linkedPr;

  const TasksEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.assignees,
    required this.priority,
    required this.workspaceId,
    required this.teamId,
    required this.createdAt,
    this.milestone,
    this.milestoneId,
    this.status = TaskStatus.todo,
    this.dueDate,
    this.htmlUrl,
    this.linkedPr,
  });

  bool get hasPullRequest => linkedPr != null;

  /// Open task past its own [dueDate].
  bool get isOverdue {
    if (status == TaskStatus.done || dueDate == null) return false;
    final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    return due.isBefore(todayDate);
  }

  @override
  String toString() {
    final assigneeNames = assignees.map((m) => m.memberName).join(', ');
    return 'TasksEntity('
        'id: $id, '
        'title: $title, '
        'description: $description, '
        'assignees: [$assigneeNames], '
        'priority: ${priority.name}, '
        'milestone: $milestone, '
        'milestoneId: $milestoneId, '
        'workspaceId: $workspaceId, '
        'teamId: $teamId, '
        'status: ${status.name}, '
        'createdAt: $createdAt, '
        'dueDate: $dueDate, '
        'linkedPr: $linkedPr'
        ')';
  }
}
