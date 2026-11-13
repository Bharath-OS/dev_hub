part of 'watch_team_bloc.dart';

sealed class WatchTeamEvent extends Equatable {
  const WatchTeamEvent();
}

class WatchAllTeamsEvent extends WatchTeamEvent {
  final String workspaceId;
  /// GitHub numeric id as string.
  final String memberId;
  /// Legacy fallback while some team docs still store usernames in arrays.
  final String? memberUsername;

  const WatchAllTeamsEvent({
    required this.workspaceId,
    required this.memberId,
    this.memberUsername,
  });

  @override
  List<Object?> get props => [workspaceId, memberId, memberUsername];
}
