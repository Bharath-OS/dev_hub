/// Snapshot of a task stored on a `taskStatusChanged` chat message.
///
/// Statuses use the Firestore task `state` values (`created`, `started`,
/// `in_progress`, `completed`).
class TaskStatusChatDetails {
  final String? fromStatus;
  final String? toStatus;
  final String? priority;
  final DateTime? dueDate;
  final String? milestone;

  /// Set only for tasks backed by a GitHub issue. Other tasks cannot have a
  /// linked pull request.
  final int? githubIssueNumber;

  const TaskStatusChatDetails({
    this.fromStatus,
    this.toStatus,
    this.priority,
    this.dueDate,
    this.milestone,
    this.githubIssueNumber,
  });

  bool get hasGitHubIssue => githubIssueNumber != null;
}
