import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';

class IssueModel {
  final String issueId;
  final int? githubIssueNumber;
  final String title;
  final String description;
  final String assignee;
  final List<String> assignees;
  final String workspaceId;
  final String teamId;
  final String state;
  final String? milestone;
  final String? milestoneId;
  final String? priority;
  final String? htmlUrl;
  final String createdAt;
  final String updatedAt;
  final String? dueDate;
  final TaskLinkedPr? linkedPr;

  IssueModel({
    required this.issueId,
    required this.title,
    required this.description,
    required this.workspaceId,
    required this.teamId,
    required this.createdAt,
    required this.updatedAt,
    this.assignee = '',
    this.assignees = const [],
    this.githubIssueNumber,
    this.state = 'open',
    this.milestone,
    this.milestoneId,
    this.priority,
    this.htmlUrl,
    this.dueDate,
    this.linkedPr,
  });

  static List<String> _parseAssignees(Map<String, dynamic> json) {
    final raw = json['assignees'];
    if (raw is List) {
      return raw
          .map((e) {
            if (e is String) return e;
            if (e is Map) return (e['login'] ?? '').toString();
            return e.toString();
          })
          .where((e) => e.isNotEmpty)
          .toList();
    }
    final single = (json['assignee'] ?? '').toString();
    if (single.isEmpty) return const [];
    return single
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }

  static TaskLinkedPr? _parseLinkedPr(dynamic raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final number = map['number'];
    final htmlUrl = (map['html_url'] ?? map['htmlUrl'] ?? '').toString();
    if (number == null || htmlUrl.isEmpty) return null;
    return TaskLinkedPr(
      number: number is int ? number : int.tryParse(number.toString()) ?? 0,
      htmlUrl: htmlUrl,
      title: (map['title'] ?? '').toString(),
      state: (map['state'] ?? 'open').toString(),
      merged: map['merged'] == true,
      authorLogin: (map['author_login'] ?? map['authorLogin'] ?? '').toString(),
      updatedAt: _parseDate(map['updated_at'] ?? map['updatedAt']),
    );
  }

  factory IssueModel.fromFirestore(Map<String, dynamic> json) {
    final parsed = _parseAssignees(json);
    return IssueModel(
      issueId: (json['issueId'] ?? json['issue_id'] ?? '').toString(),
      githubIssueNumber: json['github_issue_number'] as int?,
      title: (json['title'] ?? '') as String,
      description: (json['description'] ?? json['body'] ?? '') as String,
      assignee: parsed.isNotEmpty
          ? parsed.first
          : (json['assignee'] ?? '') as String,
      assignees: parsed,
      workspaceId:
          (json['workspaceId'] ?? json['workspace_id'] ?? '') as String,
      teamId: (json['teamId'] ?? json['team_id'] ?? '').toString(),
      state: (json['state'] ?? 'open') as String,
      milestone: json['milestone'] as String?,
      milestoneId: (json['milestoneId'] ?? json['milestone_id']) as String?,
      priority: json['priority'] as String?,
      htmlUrl: json['html_url'] as String?,
      createdAt: (json['createdAt'] ?? json['created_at'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? json['updated_at'] ?? '').toString(),
      dueDate: (json['dueDate'] ?? json['due_date'])?.toString(),
      linkedPr: _parseLinkedPr(json['linked_pr'] ?? json['linkedPr']),
    );
  }

  /// Maps a GitHub Issues API response into our Firestore-ready model.
  factory IssueModel.fromGitHub({
    required Map<String, dynamic> json,
    required String workspaceId,
    required String teamId,
    String? milestone,
    String? milestoneId,
    String? priority,
    String? dueDate,
    TaskLinkedPr? linkedPr,
  }) {
    final number = json['number'] as int?;
    final rawAssignees = json['assignees'] as List<dynamic>?;
    final parsed = rawAssignees == null
        ? <String>[]
        : rawAssignees
            .map((e) => (e as Map<String, dynamic>)['login'] as String? ?? '')
            .where((e) => e.isNotEmpty)
            .toList();

    return IssueModel(
      issueId: number?.toString() ?? (json['id']?.toString() ?? ''),
      githubIssueNumber: number,
      title: (json['title'] ?? '') as String,
      description: (json['body'] ?? '') as String,
      assignee: parsed.isNotEmpty ? parsed.first : '',
      assignees: parsed,
      workspaceId: workspaceId,
      teamId: teamId,
      state: (json['state'] ?? 'open') as String,
      milestone: milestone,
      milestoneId: milestoneId,
      priority: priority,
      htmlUrl: json['html_url'] as String?,
      createdAt: (json['created_at'] ?? DateTime.now().toIso8601String())
          .toString(),
      updatedAt: (json['updated_at'] ?? DateTime.now().toIso8601String())
          .toString(),
      dueDate: dueDate,
      linkedPr: linkedPr,
    );
  }

  Map<String, dynamic>? _linkedPrToFirestore() {
    final pr = linkedPr;
    if (pr == null) return null;
    return {
      'number': pr.number,
      'html_url': pr.htmlUrl,
      'title': pr.title,
      'state': pr.state,
      'merged': pr.merged,
      'author_login': pr.authorLogin,
      'updated_at': pr.updatedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toFirestore() {
    return {
      'issueId': issueId,
      'github_issue_number': githubIssueNumber,
      'title': title,
      'description': description,
      'assignee': assignees.isNotEmpty ? assignees.first : assignee,
      'assignees': assignees.isNotEmpty
          ? assignees
          : (assignee.isEmpty ? <String>[] : [assignee]),
      'workspace_id': workspaceId,
      'team_id': teamId,
      'state': state,
      'milestone': milestone,
      'milestoneId': milestoneId,
      'priority': priority,
      'html_url': htmlUrl,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'dueDate': dueDate,
      'linked_pr': _linkedPrToFirestore(),
    };
  }

  bool get isClosed => state == 'closed';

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

    final names = assignees.isNotEmpty
        ? assignees
        : (assignee.isEmpty ? <String>[] : [assignee]);

    return TasksEntity(
      id: issueId,
      title: title,
      description: description,
      assignees: names
          .map(
            (login) => MemberModel(
              uid: login,
              memberName: login,
              memberEmail: '',
              memberAvatarUrl: '',
              role: 'developer',
              joinedAt: DateTime.now(),
              githubUsername: login,
              workspaceId: workspaceId,
              invitedBy: null,
            ),
          )
          .toList(),
      priority: parsedPriority,
      milestone: milestone,
      milestoneId: milestoneId,
      workspaceId: workspaceId,
      teamId: int.tryParse(teamId) ?? 0,
      status: parsedStatus,
      createdAt: DateTime.tryParse(createdAt) ?? DateTime.now(),
      dueDate: _parseDate(dueDate),
      htmlUrl: htmlUrl,
      linkedPr: linkedPr,
    );
  }
}
