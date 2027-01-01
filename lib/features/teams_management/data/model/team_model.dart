import 'package:dev_hub/core/utils/firestore_time.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';

class TeamModel extends TeamEntity {
  TeamModel({
    required super.id,
    required super.workspaceId,
    required super.orgName,
    required super.name,
    required super.description,
    required super.avatarUrl,
    required super.githubTeamSlug,
    required super.githubRepoName,
    required super.githubRepoFullName,
    super.githubRepoId,
    super.githubRepoConnectionStatus,
    required super.createdAt,
    required super.updatedAt,
    required super.membersIds,
    required super.teamLeadIds,
    required super.privacy,
    required super.permission,
    required super.memberCount,
    required super.repoCount,
  });

  TeamModel.fromMap(Map<String, dynamic> map)
    : super(
        id: map['id'] ?? 0,
        workspaceId: map['workspace id'] ?? '',
        name: map['name'] ?? map['team name'] ?? '',
        orgName: map['organization']?['login'] ?? map['org name'] ?? '',
        description: map['description'] ?? map['team description'] ?? '',
        avatarUrl: map['avatar url'] ?? '',
        privacy: map['privacy'] ?? '',
        permission: map['permission'] ?? '',
        memberCount: map['members_count'] ?? map['members count'] ?? 0,
        repoCount: map['repos_count'] ?? map['repos count'] ?? 0,
        githubTeamSlug: map['slug'] ?? map['team slug'] ?? '',
        githubRepoName: map['linked repo name'] ?? '',
        githubRepoFullName: map['linked repo full name'] ?? '',
        githubRepoId: _readRepoId(map['linked repo id']),
        githubRepoConnectionStatus: parseRepoConnectionStatus(
          map['github repo connection status']?.toString(),
        ),
        createdAt: readFirestoreDateTime(map['created_at'] ?? map['created at']) ??
            DateTime.now(),
        updatedAt: readFirestoreDateTime(map['updated_at'] ?? map['updated at']) ??
            DateTime.now(),
        // Canonical: `member ids` / `team lead ids` (GitHub ids as strings).
        // Legacy fallback: `members` / `team leads` (old username values).
        membersIds:
            (map['member ids'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            (map['members'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        teamLeadIds:
            (map['team lead ids'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            (map['team leads'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'workspace id': workspaceId,
      'name': name,
      'org name': orgName,
      'description': description,
      'avatar url': avatarUrl,
      'privacy': privacy,
      'permission': permission,
      'members count': memberCount,
      'repos count': repoCount,
      'team slug': githubTeamSlug,
      'linked repo name': githubRepoName,
      'linked repo full name': githubRepoFullName,
      if (githubRepoId != null) 'linked repo id': githubRepoId,
      if (githubRepoConnectionStatus != GitHubRepoConnectionStatus.unknown)
        'github repo connection status': _connectionFirestoreValue(
          githubRepoConnectionStatus,
        ),
      'created at': firestoreServerTime(),
      'updated at': firestoreServerTime(),
      'member ids': membersIds,
      'team lead ids': teamLeadIds,
    };
  }

  TeamModel copyWith({
    int? id,
    String? workspaceId,
    String? orgName,
    String? name,
    String? description,
    String? avatarUrl,
    String? privacy,
    String? permission,
    int? memberCount,
    int? repoCount,
    int? githubTeamId,
    String? githubTeamSlug,
    String? githubRepoName,
    String? githubRepoFullName,
    int? githubRepoId,
    GitHubRepoConnectionStatus? githubRepoConnectionStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<String>? membersIds,
    List<String>? teamLeadIds,
  }) {
    return TeamModel(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      orgName: orgName ?? this.orgName,
      name: name ?? this.name,
      description: description ?? this.description,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      githubTeamSlug: githubTeamSlug ?? this.githubTeamSlug,
      githubRepoName: githubRepoName ?? this.githubRepoName,
      githubRepoFullName: githubRepoFullName ?? this.githubRepoFullName,
      githubRepoId: githubRepoId ?? this.githubRepoId,
      githubRepoConnectionStatus:
          githubRepoConnectionStatus ?? this.githubRepoConnectionStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      membersIds: membersIds ?? this.membersIds,
      teamLeadIds: teamLeadIds ?? this.teamLeadIds,
      privacy: privacy ?? this.privacy,
      permission: permission ?? this.permission,
      memberCount: memberCount ?? this.memberCount,
      repoCount: repoCount ?? this.repoCount,
    );
  }

  static int? _readRepoId(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw);
    return null;
  }

  static String _connectionFirestoreValue(GitHubRepoConnectionStatus status) {
    switch (status) {
      case GitHubRepoConnectionStatus.connected:
        return 'connected';
      case GitHubRepoConnectionStatus.disconnected:
        return 'disconnected';
      case GitHubRepoConnectionStatus.noAccess:
        return 'no_access';
      case GitHubRepoConnectionStatus.unknown:
        return '';
    }
  }
}
