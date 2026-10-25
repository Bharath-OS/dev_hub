import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';

class IssueModel {
  final String issueId;
  final int? githubIssueNumber;
  final String title;
  final String description;
  final String assignee;
  final String workspaceId;
  final String teamId;
  final String state;
  final String? milestone;
  final String? priority;
  final String? htmlUrl;
  final String createdAt;
  final String updatedAt;

  IssueModel({
    required this.issueId,
    required this.title,
    required this.description,
    required this.assignee,
    required this.workspaceId,
    required this.teamId,
    required this.createdAt,
    required this.updatedAt,
    this.githubIssueNumber,
    this.state = 'open',
    this.milestone,
    this.priority,
    this.htmlUrl,
  });

  factory IssueModel.fromFirestore(Map<String, dynamic> json) {
    return IssueModel(
      issueId: (json['issueId'] ?? json['issue_id'] ?? '').toString(),
      githubIssueNumber: json['github_issue_number'] as int?,
      title: (json['title'] ?? '') as String,
      description: (json['description'] ?? json['body'] ?? '') as String,
      assignee: (json['assignee'] ?? '') as String,
      workspaceId: (json['workspaceId'] ?? json['workspace_id'] ?? '') as String,
      teamId: (json['teamId'] ?? json['team_id'] ?? '').toString(),
      state: (json['state'] ?? 'open') as String,
      milestone: json['milestone'] as String?,
      priority: json['priority'] as String?,
      htmlUrl: json['html_url'] as String?,
      createdAt: (json['createdAt'] ?? json['created_at'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? json['updated_at'] ?? '').toString(),
    );
  }

  /// Maps a GitHub Issues API response into our Firestore-ready model.
  factory IssueModel.fromGitHub({
    required Map<String, dynamic> json,
    required String workspaceId,
    required String teamId,
    String? milestone,
    String? priority,
  }) {
    final number = json['number'] as int?;
    final assignees = json['assignees'] as List<dynamic>?;
    final firstAssignee = assignees != null && assignees.isNotEmpty
        ? (assignees.first as Map<String, dynamic>)['login'] as String? ?? ''
        : '';

    return IssueModel(
      issueId: number?.toString() ?? (json['id']?.toString() ?? ''),
      githubIssueNumber: number,
      title: (json['title'] ?? '') as String,
      description: (json['body'] ?? '') as String,
      assignee: firstAssignee,
      workspaceId: workspaceId,
      teamId: teamId,
      state: (json['state'] ?? 'open') as String,
      milestone: milestone,
      priority: priority,
      htmlUrl: json['html_url'] as String?,
      createdAt: (json['created_at'] ?? DateTime.now().toIso8601String())
          .toString(),
      updatedAt: (json['updated_at'] ?? DateTime.now().toIso8601String())
          .toString(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'issueId': issueId,
      'github_issue_number': githubIssueNumber,
      'title': title,
      'description': description,
      'assignee': assignee,
      'workspace_id': workspaceId,
      'team_id': teamId,
      'state': state,
      'milestone': milestone,
      'priority': priority,
      'html_url': htmlUrl,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  TasksEntity toEntity() {
    final parsedPriority = TaskPriority.values.firstWhere(
      (p) => p.name == (priority ?? '').toLowerCase(),
      orElse: () => TaskPriority.medium,
    );
    final parsedStatus = switch (state) {
      'closed' => TaskStatus.done,
      'in_progress' => TaskStatus.inProgress,
      'in_review' => TaskStatus.inReview,
      _ => TaskStatus.todo,
    };

    return TasksEntity(
      id: issueId,
      title: title,
      description: description,
      assignees: assignee.isEmpty
          ? const []
          : [
              MemberModel(
                uid: assignee,
                memberName: assignee,
                memberEmail: '',
                memberAvatarUrl: '',
                role: 'developer',
                joinedAt: DateTime.now(),
                githubUsername: assignee,
                workspaceId: workspaceId,
                invitedBy: null,
              ),
            ],
      priority: parsedPriority,
      milestone: milestone,
      workspaceId: workspaceId,
      teamId: int.tryParse(teamId) ?? 0,
      status: parsedStatus,
      createdAt: DateTime.tryParse(createdAt) ?? DateTime.now(),
    );
  }
}
