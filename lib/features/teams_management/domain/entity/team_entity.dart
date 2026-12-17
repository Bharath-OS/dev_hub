import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';

abstract class TeamEntity {
  final int id;
  final String workspaceId;
  final String orgName;
  final String name;
  final String description;
  final String avatarUrl;
  final String privacy;
  final String permission;
  final int memberCount;
  final int repoCount;
  final String githubTeamSlug;
  final String githubRepoName;
  final String githubRepoFullName;
  final int? githubRepoId;
  final GitHubRepoConnectionStatus githubRepoConnectionStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<String> membersIds;
  final List<String> teamLeadIds;
  TeamEntity({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.description,
    required this.avatarUrl,
    required this.githubTeamSlug,
    required this.githubRepoName,
    required this.githubRepoFullName,
    this.githubRepoId,
    this.githubRepoConnectionStatus = GitHubRepoConnectionStatus.unknown,
    required this.createdAt,
    required this.updatedAt,
    required this.membersIds,
    required this.teamLeadIds,
    required this.orgName,
    required this.privacy,
    required this.permission,
    required this.memberCount,
    required this.repoCount,
  });

  /// Owner login for GitHub repo APIs. Prefers [orgName], else parses
  /// [githubRepoFullName] (`owner/repo`) so older team docs still work.
  String get resolvedOwner {
    if (orgName.isNotEmpty) return orgName;
    final parts = githubRepoFullName.split('/');
    if (parts.length >= 2 && parts.first.isNotEmpty) return parts.first;
    return '';
  }

  /// Repo name for GitHub APIs. Prefers [githubRepoName], else parses
  /// [githubRepoFullName].
  String get resolvedRepo {
    if (githubRepoName.isNotEmpty) return githubRepoName;
    final parts = githubRepoFullName.split('/');
    if (parts.length >= 2) return parts.sublist(1).join('/');
    return githubRepoFullName;
  }
}
