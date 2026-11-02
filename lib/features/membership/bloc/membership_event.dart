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

  const InviteMembersEvent({
    required this.invitees,
    required this.workspace,
    this.team,
  });

  @override
  List<Object?> get props => [invitees, workspace, team];
}
