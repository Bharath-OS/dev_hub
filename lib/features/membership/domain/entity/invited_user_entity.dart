import '../../../../core/constants/repo_roles.dart';

class InvitedUserEntity {
  /// GitHub numeric user id. Unused by the workspace flow, which identifies
  /// people by username when granting repository access, so it defaults to 0
  /// for members sourced from the organization members list.
  final int inviteeId;
  final String username;
  final String fullName;
  final String avatarUrl;
  RepoRoles role; // e.g. 'Developer', 'Team Lead'

  InvitedUserEntity({
    this.inviteeId = 0,
    required this.username,
    required this.fullName,
    required this.avatarUrl,
    this.role = RepoRoles.developer,
  });
}
