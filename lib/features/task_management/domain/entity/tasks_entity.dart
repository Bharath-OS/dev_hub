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

class TasksEntity {
  final String id;
  final String title;
  final String description;
  final List<MemberEntity> assignees;
  final TaskPriority priority;
  final String? milestone;
  final String workspaceId;
  final int teamId;
  final TaskStatus status;
  final DateTime createdAt;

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
    this.status = TaskStatus.todo,
  });

  @override
  String toString() {
    final assigneeNames =
        assignees.map((m) => m.memberName).join(', ');
    return 'TasksEntity('
        'id: $id, '
        'title: $title, '
        'description: $description, '
        'assignees: [$assigneeNames], '
        'priority: ${priority.name}, '
        'milestone: $milestone, '
        'workspaceId: $workspaceId, '
        'teamId: $teamId, '
        'status: ${status.name}, '
        'createdAt: $createdAt'
        ')';
  }
}
