import 'package:dev_hub/core/utils/firestore_time.dart';
import 'package:dev_hub/features/workspace/domain/announcement_posting.dart';

import '../../domain/entity/workspace_entity.dart';

class WorkspaceModel extends WorkspaceEntity {
  WorkspaceModel({
    required super.name,
    required super.id,
    required super.orgId,
    required super.githubOrgLogin,
    required super.repositoryName,
    required super.adminId,
    super.avatarUrl,
    super.numberOfTeams,
    super.adminUids,
    super.memberUids,
    super.teamLeadIds,
    super.announcementPosting,
    super.description,
    super.createdAt,
    super.updatedAt,
  });

  factory WorkspaceModel.fromFirestore(Map<String, dynamic> data) {
    return WorkspaceModel(
      name: data['Name'],
      id: data['Id'],
      description: data['Description'] ?? '',
      orgId: data['Organization Id'],
      githubOrgLogin: data['Organization Name'],
      repositoryName: data['Repository Name'] ?? '',
      avatarUrl: data['Avatar Url'] ?? data['avatarUrl'],
      adminId: data['Admin Id'],
      numberOfTeams: _readInt(data['number of teams'] ?? data['numberOfTeams']),
      adminUids:
          (data['adminUids'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      memberUids:
          (data['memberUids'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      teamLeadIds:
          (data['teamLeadIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList() ??
          [],
      announcementPosting: AnnouncementPosting.parse(
        data['announcementPosting'],
      ),
      createdAt: readFirestoreDateTime(data['Created At']),
      updatedAt: readFirestoreDateTime(data['Updated At']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'Id': super.id,
      'Name': super.name,
      'Description': super.description,
      'Organization Id': super.orgId,
      'Organization Name': super.githubOrgLogin,
      'Repository Name': super.repositoryName,
      'Avatar Url': super.avatarUrl ?? '',
      'Admin Id': super.adminId,
      'adminUids': super.adminUids,
      'memberUids': super.memberUids,
      'teamLeadIds': super.teamLeadIds,
      'announcementPosting': super.announcementPosting.wireName,
      'number of teams': super.numberOfTeams,
      'Created At': firestoreServerTime(),
      'Updated At': firestoreServerTime(),
    };
  }

  static int _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
