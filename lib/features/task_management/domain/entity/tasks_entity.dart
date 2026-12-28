import 'package:dev_hub/core/utils/calendar_date.dart';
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
  /// Due dates are calendar dates (not timestamps). A task is overdue when the
  /// local due day is strictly before today's local day and status is not
  /// Completed/Closed. Uses [CalendarDate] so UTC midnights and date-only
  /// strings compare on the device timezone (e.g. IST).
  bool get isOverdue => isOverdueAt(DateTime.now());

  /// Same as [isOverdue] with an injectable clock for tests.
  bool isOverdueAt(DateTime now) {
    if (isFinished || dueDate == null) return false;
    return CalendarDate.isBeforeDay(dueDate!, now);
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
