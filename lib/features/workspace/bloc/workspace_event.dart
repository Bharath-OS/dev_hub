part of 'workspace_bloc.dart';

sealed class WorkspaceEvent extends Equatable {
  const WorkspaceEvent();
}

class WatchWorkspacesEvent extends WorkspaceEvent {
  final String userGithubId;
  const WatchWorkspacesEvent(this.userGithubId);

  @override
  List<Object?> get props => [userGithubId];
}