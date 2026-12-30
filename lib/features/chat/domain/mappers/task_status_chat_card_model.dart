import 'package:dev_hub/features/chat/domain/entity/task_status_chat_details.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';

/// Presentation-neutral view data for a task status update in team chat.
class TaskStatusChatCardModel {
  final String headline;
  final String title;

  /// Null when an older message's status cannot be recovered from its text.
  final TaskStatus? toStatus;
  final TaskStatus? fromStatus;
  final TaskPriority? priority;
  final DateTime? dueDate;
  final String? milestone;
  final List<String> assignees;
  final int? githubIssueNumber;
  final int? prNumber;
  final String? prUrl;

  /// False when only the title and status are known.
  final bool hasDetails;

  const TaskStatusChatCardModel({
    required this.headline,
    required this.title,
    this.toStatus,
    this.fromStatus,
    this.priority,
    this.dueDate,
    this.milestone,
    this.assignees = const [],
    this.githubIssueNumber,
    this.prNumber,
    this.prUrl,
    this.hasDetails = false,
  });

  /// Pull requests exist only for tasks backed by a GitHub issue.
  bool get supportsPullRequest => githubIssueNumber != null;

  /// [liveTask] fills in details for older messages that stored no snapshot.
  factory TaskStatusChatCardModel.from({
    required String text,
    String? taskTitle,
    TaskStatusChatDetails? details,
    List<String> assigneeLogins = const [],
    int? prNumber,
    String? prUrl,
    TasksEntity? liveTask,
  }) {
    final title = (taskTitle ?? '').trim();
    final legacy = details == null ? _parseLegacy(text, title) : null;
    final to = details?.toStatus != null
        ? TaskStatusWorkflow.fromFirestoreState(details!.toStatus!)
        : legacy?.to;
    final from = details?.fromStatus != null
        ? TaskStatusWorkflow.fromFirestoreState(details!.fromStatus!)
        : null;
    final reopened =
        legacy?.reopened ??
        (from != null &&
            to != null &&
            TaskStatusWorkflow.isFinished(from) &&
            !TaskStatusWorkflow.isFinished(to));

    final headline = reopened
        ? 'Task reopened'
        : switch (to) {
            TaskStatus.created => 'Task moved to Created',
            TaskStatus.started => 'Task started',
            TaskStatus.inProgress => 'Task in progress',
            TaskStatus.completed || TaskStatus.closed => 'Task completed',
            null => 'Task updated',
          };
    final displayTitle = title.isNotEmpty
        ? title
        : (liveTask?.title ?? (text.trim().isEmpty ? 'Task' : text.trim()));

    if (details != null) {
      final linked = details.hasGitHubIssue;
      return TaskStatusChatCardModel(
        headline: headline,
        title: displayTitle,
        fromStatus: from,
        toStatus: to,
        priority: _priority(details.priority),
        dueDate: details.dueDate,
        milestone: _clean(details.milestone),
        assignees: assigneeLogins,
        githubIssueNumber: details.githubIssueNumber,
        prNumber: linked ? prNumber : null,
        prUrl: linked ? _clean(prUrl) : null,
        hasDetails: true,
      );
    }

    final linked = liveTask?.hasGitHubIssue ?? false;
    final pr = linked ? liveTask!.linkedPr : null;
    return TaskStatusChatCardModel(
      headline: headline,
      title: displayTitle,
      toStatus: to,
      priority: liveTask?.priority,
      dueDate: liveTask?.dueDate,
      milestone: _clean(liveTask?.milestone),
      assignees:
          liveTask?.assignees.map((m) => m.memberName).toList() ?? const [],
      githubIssueNumber: linked
          ? (liveTask!.githubIssueNumber ?? int.tryParse(liveTask.id))
          : null,
      prNumber: pr?.number,
      prUrl: _clean(pr?.htmlUrl),
      hasDetails: liveTask != null,
    );
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static TaskPriority? _priority(String? value) {
    for (final priority in TaskPriority.values) {
      if (priority.name == value?.toLowerCase()) return priority;
    }
    return null;
  }

  /// Recovers the status from the one-line text older clients posted.
  static ({TaskStatus to, bool reopened})? _parseLegacy(
    String text,
    String title,
  ) {
    final body = text.trim();
    final marker = title.isEmpty ? 'a task' : title;
    final index = body.indexOf(' $marker');
    if (index < 0) return null;
    final before = body.substring(0, index);
    final after = body.substring(index + marker.length + 1).trim();

    ({TaskStatus to, bool reopened}) moved(TaskStatus to) =>
        (to: to, reopened: false);

    if (before.endsWith(' reopened')) {
      return (to: TaskStatus.started, reopened: true);
    }
    if (before.endsWith(' completed')) return moved(TaskStatus.completed);
    if (before.endsWith(' started')) return moved(TaskStatus.started);
    if (before.endsWith(' submitted') && after == 'for review') {
      return moved(TaskStatus.inProgress);
    }
    if (before.endsWith(' moved') && after == 'to Created') {
      return moved(TaskStatus.created);
    }
    if (before.endsWith(' marked')) {
      if (after == 'in progress') return moved(TaskStatus.inProgress);
      if (after == 'started') return moved(TaskStatus.started);
    }
    return null;
  }
}
