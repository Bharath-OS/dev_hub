import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';

class MilestoneModel extends MilestoneEntity {
  const MilestoneModel({
    required super.id,
    required super.workspaceId,
    required super.title,
    required super.description,
    required super.state,
    required super.openIssueCount,
    required super.closedIssueCount,
    required super.owner,
    required super.repo,
    required super.createdBy,
    required super.createdAt,
    required super.updatedAt,
    super.dueDate,
  });

  factory MilestoneModel.fromFirestore(
    Map<String, dynamic> data, {
    String? documentId,
  }) {
    final rawId = (data['id'] ?? '').toString();
    return MilestoneModel(
      id: rawId.isNotEmpty ? rawId : (documentId ?? ''),
      workspaceId: (data['workspaceId'] ?? data['workspace_id'] ?? '').toString(),
      title: (data['title'] ?? '') as String,
      description: (data['description'] ?? '') as String,
      dueDate: _parseDate(data['dueDate'] ?? data['due_date']),
      state: (data['state'] ?? 'open') as String,
      openIssueCount: _readInt(data['openIssueCount'] ?? data['open_issue_count']),
      closedIssueCount:
          _readInt(data['closedIssueCount'] ?? data['closed_issue_count']),
      owner: (data['owner'] ?? '') as String,
      repo: (data['repo'] ?? '') as String,
      createdBy: (data['createdBy'] ?? data['created_by'] ?? '') as String,
      createdAt: _parseDate(data['createdAt'] ?? data['created_at']) ??
          DateTime.now(),
      updatedAt: _parseDate(data['updatedAt'] ?? data['updated_at']) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'workspaceId': workspaceId,
      'title': title,
      'description': description,
      'dueDate': dueDate?.toIso8601String(),
      'state': state,
      'openIssueCount': openIssueCount,
      'closedIssueCount': closedIssueCount,
      'owner': owner,
      'repo': repo,
      'createdBy': createdBy,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  MilestoneEntity toEntity() => this;

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  static int _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
