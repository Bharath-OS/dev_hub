import 'package:dev_hub/core/utils/calendar_date.dart';
import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';

class IssueModel {
  final String issueId;
  final int? githubIssueNumber;
  final String title;
  final String description;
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
  final String? createdByLogin;
  final String? createdByUid;
  final String? createdByDisplayName;
  final String? owner;
  final String? repo;

  IssueModel({
    required this.issueId,
    required this.title,
    required this.description,
    required this.workspaceId,
    required this.teamId,
    required this.createdAt,
    required this.updatedAt,
    this.assignees = const [],
    this.githubIssueNumber,
    this.state = 'open',
    this.milestone,
    this.milestoneId,
    this.priority,
    this.htmlUrl,
    this.dueDate,
    this.linkedPr,
    this.createdByLogin,
    this.createdByUid,
    this.createdByDisplayName,
    this.owner,
    this.repo,
  });

  /// Prefer `assignees[]`; fall back to legacy singular `assignee`.
  static List<String> _parseAssignees(Map<String, dynamic> json) {
    final raw = json['assignees'];
    if (raw is List) {
      final parsed = raw
          .map((e) {
            if (e is String) return e;
            if (e is Map) return (e['login'] ?? '').toString();
            return e.toString();
          })
          .where((e) => e.isNotEmpty)
          .toList();
      if (parsed.isNotEmpty) return parsed;
    }
    final single = (json['assignee'] ?? '').toString().trim();
    if (single.isEmpty) return const [];
    return single
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// Due dates → local calendar day for overdue comparisons.
  static DateTime? _parseDueDate(dynamic value) => CalendarDate.tryParse(value);

  /// Linked PR timestamps keep clock time (not date-only).
  static DateTime? _parseDateTime(dynamic value) =>
      CalendarDate.tryParseDateTime(value);

  /// Preserve the historical stored string format for the stakeholder portal.
  static String? _dueDateStorageValue(dynamic value) {
    if (value == null) return null;
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    final instant = CalendarDate.tryParseDateTime(value);
    return instant?.toIso8601String();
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
      updatedAt: _parseDateTime(map['updated_at'] ?? map['updatedAt']),
    );
  }

  factory IssueModel.fromFirestore(Map<String, dynamic> json) {
    final parsed = _parseAssignees(json);
    return IssueModel(
      issueId: (json['issueId'] ?? json['issue_id'] ?? '').toString(),
      githubIssueNumber: json['github_issue_number'] as int?,
      title: (json['title'] ?? '') as String,
      description: (json['description'] ?? json['body'] ?? '') as String,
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
      dueDate: _dueDateStorageValue(json['dueDate'] ?? json['due_date']),
      linkedPr: _parseLinkedPr(json['linked_pr'] ?? json['linkedPr']),
      createdByLogin: (json['createdByLogin'] ?? json['created_by_login'])
          ?.toString(),
      createdByUid: (json['createdByUid'] ?? json['created_by_uid'])
          ?.toString(),
      createdByDisplayName:
          (json['createdByDisplayName'] ?? json['created_by_display_name'])
              ?.toString(),
      owner: (json['owner'] ?? json['repo_owner'])?.toString(),
      repo: (json['repo'] ?? json['repo_name'])?.toString(),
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
    String? createdByLogin,
    String? createdByUid,
    String? createdByDisplayName,
    String? owner,
    String? repo,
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
      createdByLogin: createdByLogin,
      createdByUid: createdByUid,
      createdByDisplayName: createdByDisplayName,
      owner: owner,
      repo: repo,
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
      'assignees': assignees,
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
      'createdByLogin': createdByLogin,
      'createdByUid': createdByUid,
      'createdByDisplayName': createdByDisplayName,
      'owner': owner,
      'repo': repo,
    };
  }

  bool get isClosed => TaskStatusWorkflow.isTerminalFirestoreState(state);

  bool get linkedToGitHub =>
      githubIssueNumber != null ||
      (int.tryParse(issueId) != null && (htmlUrl ?? '').isNotEmpty);

  TasksEntity toEntity() {
    final parsedPriority = TaskPriority.values.firstWhere(
      (p) => p.name == (priority ?? '').toLowerCase(),
      orElse: () => TaskPriority.medium,
    );
    var parsedStatus = TaskStatusWorkflow.fromFirestoreState(state);
    if ((parsedStatus == TaskStatus.created ||
            parsedStatus == TaskStatus.started) &&
        linkedPr != null &&
        linkedPr!.isOpen) {
      parsedStatus = TaskStatus.inProgress;
    }

    return TasksEntity(
      id: issueId,
      title: title,
      description: description,
      assignees: assignees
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
      githubIssueNumber: githubIssueNumber,
      status: parsedStatus,
      createdAt: DateTime.tryParse(createdAt) ?? DateTime.now(),
      dueDate: _parseDueDate(dueDate),
      htmlUrl: htmlUrl,
      linkedPr: linkedPr,
      createdByLogin: createdByLogin,
      createdByUid: createdByUid,
      createdByDisplayName: createdByDisplayName,
      owner: owner,
      repo: repo,
    );
  }
}
