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
      numberOfTeams: data['number of teams'] ?? 0,
      adminUids: (data['adminUids'] as List<dynamic>?)?.cast<String>() ?? [],
      memberUids: (data['memberUids'] as List<dynamic>?)?.cast<String>() ?? [],
      createdAt: data['Created At'] != null
          ? DateTime.parse(data['Created At'])
          : null,
      updatedAt: data['Updated At'] != null
          ? DateTime.parse(data['Updated At'])
          : null,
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
      'number of teams': super.numberOfTeams,
      'Created At': super.createdAt.toIso8601String(),
      'Updated At': super.updatedAt.toIso8601String(),
    };
  }
}
