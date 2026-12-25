part of 'membership_bloc.dart';

sealed class MembershipEvent extends Equatable {
  const MembershipEvent();
}

class InviteMembersEvent extends MembershipEvent {
  final List<InvitedUserEntity> invitees;
  final WorkspaceEntity workspace;

  /// When non-null, invitees are added to this GitHub team (not as direct
  /// repository collaborators).
  final TeamEntity? team;

  /// When true, also grant GitHub repository collaborator access after the
  /// Firestore membership write succeeds.
  final bool grantRepoAccess;

  const InviteMembersEvent({
    required this.invitees,
    required this.workspace,
    this.team,
    this.grantRepoAccess = false,
  });

  @override
  List<Object?> get props => [invitees, workspace, team, grantRepoAccess];
}

class RemoveTeamMemberEvent extends MembershipEvent {
  final String orgName;
  final String teamSlug;
  final String workspaceId;
  final String teamId;
  final String memberUid;
  final String username;

  const RemoveTeamMemberEvent({
    required this.orgName,
    required this.teamSlug,
    required this.workspaceId,
    required this.teamId,
    required this.memberUid,
    required this.username,
  });

  @override
  List<Object?> get props => [
    orgName,
    teamSlug,
    workspaceId,
    teamId,
    memberUid,
    username,
  ];
}

class UpdateTeamMemberRoleEvent extends MembershipEvent {
  final String orgName;
  final String teamSlug;
  final String workspaceId;
  final String teamId;
  final String memberUid;
  final String username;
  final RepoRoles role;
  final String? owner;
  final String? repo;

  const UpdateTeamMemberRoleEvent({
    required this.orgName,
    required this.teamSlug,
    required this.workspaceId,
    required this.teamId,
    required this.memberUid,
    required this.username,
    required this.role,
    this.owner,
    this.repo,
  });

  @override
  List<Object?> get props => [
    orgName,
    teamSlug,
    workspaceId,
    teamId,
    memberUid,
    username,
    role,
    owner,
    repo,
  ];
}

/// Backfills the signed-in user into team Members when missing (e.g. creator).
class EnsureSelfOnTeamEvent extends MembershipEvent {
  final String workspaceId;
  final String teamId;
  final String memberUid;
  final String username;
  final String displayName;
  final String avatarUrl;
  final String email;
  final String role;
  final bool isTeamLead;

  const EnsureSelfOnTeamEvent({
    required this.workspaceId,
    required this.teamId,
    required this.memberUid,
    required this.username,
    required this.displayName,
    required this.avatarUrl,
    required this.email,
    required this.role,
    this.isTeamLead = true,
  });

  @override
  List<Object?> get props => [
    workspaceId,
    teamId,
    memberUid,
    username,
    displayName,
    avatarUrl,
    email,
    role,
    isTeamLead,
  ];
}
