part of 'watch_milestones_bloc.dart';

sealed class WatchMilestonesEvent extends Equatable {
  const WatchMilestonesEvent();

  @override
  List<Object?> get props => [];
}

final class WatchAllMilestonesEvent extends WatchMilestonesEvent {
  final String workspaceId;

  const WatchAllMilestonesEvent(this.workspaceId);

  @override
  List<Object?> get props => [workspaceId];
}
