part of 'watch_team_members_bloc.dart';

sealed class WatchTeamMembersEvent extends Equatable {
  const WatchTeamMembersEvent();
}

class WatchTeamMembersStarted extends WatchTeamMembersEvent {
  final String workspaceId;
  final String teamId;

  const WatchTeamMembersStarted({
    required this.workspaceId,
    required this.teamId,
  });

  @override
  List<Object?> get props => [workspaceId, teamId];
}
