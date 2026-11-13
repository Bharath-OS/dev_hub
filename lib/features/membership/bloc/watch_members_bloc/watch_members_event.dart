part of 'watch_members_bloc.dart';

sealed class WatchMembersEvent extends Equatable {
  const WatchMembersEvent();
}

class WatchAllMembersEvent extends WatchMembersEvent {
  final String workspaceId;
  const WatchAllMembersEvent(this.workspaceId);

  @override
  List<Object?> get props => [workspaceId];
}