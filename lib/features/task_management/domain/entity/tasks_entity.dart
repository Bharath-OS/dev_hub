import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';

enum TaskPriority { critical, high, medium, low }

enum TaskStatus { created, started, inProgress, completed, closed }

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
  final int? githubIssueNumber;
  final TaskStatus status;
  final DateTime createdAt;
  final DateTime? dueDate;
  final String? htmlUrl;
  final TaskLinkedPr? linkedPr;
  final String? createdByLogin;
  final String? createdByUid;
  final String? createdByDisplayName;
  final String? owner;
  final String? repo;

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
    this.status = TaskStatus.created,
    this.githubIssueNumber,
    this.dueDate,
    this.htmlUrl,
    this.linkedPr,
    this.createdByLogin,
    this.createdByUid,
    this.createdByDisplayName,
    this.owner,
    this.repo,
  });

  bool get hasPullRequest => linkedPr != null;

  /// GitHub-backed tasks store the issue number. Workspace-only tasks do not.
  bool get hasGitHubIssue =>
      githubIssueNumber != null ||
      (int.tryParse(id) != null && (htmlUrl ?? '').isNotEmpty);

  bool get isFinished =>
      status == TaskStatus.completed || status == TaskStatus.closed;

  /// Open task past its own [dueDate] on the local calendar day.
  ///
  /// Uses [DateTime.toLocal] so UTC-stored midnights compare as the user's
  /// calendar day (tests run with `TZ=Asia/Kolkata`). Finished tasks are never
  /// overdue.
  bool get isOverdue {
    if (isFinished || dueDate == null) return false;
    final localDue = dueDate!.toLocal();
    final due = DateTime(localDue.year, localDue.month, localDue.day);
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
        'assignees: [$assigneeNames], '
        'createdByLogin: $createdByLogin, '
        'owner: $owner, '
        'repo: $repo, '
        'status: ${status.name}'
        ')';
  }
}
