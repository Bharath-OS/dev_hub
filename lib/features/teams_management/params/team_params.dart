import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:image_picker/image_picker.dart';

class TeamParams {
  final int? id;
  final String? workspaceId;
  final String? orgName;
  final String? name;
  final String? description;
  final String? avatarUrl;
  final XFile? avatarFile;
  final int? githubTeamId;
  final String? githubTeamSlug;
  final String? githubRepoName;
  final String? githubRepoFullName;
  final int? githubRepoId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<String>? membersIds;
  final List<String>? maintainers;
  final Privacy? privacy;
  final Permission? permission;
  final TeamEntity? originalTeamEntity;
  /// GitHub numeric id (string) — used to filter teams via `member ids`.
  final String? memberId;
  /// Optional GitHub login for legacy team docs that stored usernames.
  final String? memberUsername;
  int currentTeamCount;

  /// Creator profile used to seed team Members + count on create.
  final String? creatorGithubId;
  final String? creatorUsername;
  final String? creatorDisplayName;
  final String? creatorAvatarUrl;
  final String? creatorEmail;

  TeamParams({
    this.id,
    this.workspaceId,
    this.name,
    this.description,
    this.avatarUrl,
    this.avatarFile,
    this.githubTeamId,
    this.githubTeamSlug,
    this.githubRepoName,
    this.githubRepoFullName,
    this.githubRepoId,
    this.createdAt,
    this.updatedAt,
    this.membersIds,
    this.privacy = Privacy.secret,
    this.maintainers = const <String>[],
    this.orgName,
    this.permission = Permission.push,
    this.originalTeamEntity,
    this.currentTeamCount = 0,
    this.creatorGithubId,
    this.creatorUsername,
    this.creatorDisplayName,
    this.creatorAvatarUrl,
    this.creatorEmail,
    this.memberId,
    this.memberUsername,
  });
}

enum Privacy { secret, closed }

enum Permission { read, write, push, maintain, admin }
