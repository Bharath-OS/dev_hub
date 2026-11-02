part of 'watch_team_members_bloc.dart';

sealed class WatchTeamMembersState extends Equatable {
  const WatchTeamMembersState();
}

class WatchTeamMembersInitial extends WatchTeamMembersState {
  @override
  List<Object?> get props => [];
}

class WatchTeamMembersLoading extends WatchTeamMembersState {
  @override
  List<Object?> get props => [];
}

class WatchTeamMembersLoaded extends WatchTeamMembersState {
  final List<MemberEntity> members;

  const WatchTeamMembersLoaded(this.members);

  @override
  List<Object?> get props => [members];
}

class WatchTeamMembersFailure extends WatchTeamMembersState {
  final String message;

  const WatchTeamMembersFailure(this.message);

  @override
  List<Object?> get props => [message];
}
