part of 'workspace_action_bloc.dart';

sealed class WorkspaceActionEvent extends Equatable {
  const WorkspaceActionEvent();
}

class DeleteWorkspaceEvent extends WorkspaceActionEvent {
  final WorkspaceEntity workspace;
  const DeleteWorkspaceEvent(this.workspace);

  @override
  List<Object?> get props => [workspace];
}

class CreateWorkspaceEvent extends WorkspaceActionEvent {
  final WorkspaceParams params;
  const CreateWorkspaceEvent(this.params);

  @override
  List<Object?> get props => [params];
}

class ModifyWorkspaceEvent extends WorkspaceActionEvent {
  final WorkspaceParams params;
  const ModifyWorkspaceEvent(this.params);

  @override
  List<Object?> get props => [params];
}

class LeaveFromTheWorkspaceEvent extends WorkspaceActionEvent{
  final String userId;
  final String userRole;
  final String workspaceId;
  final String repoName;
  final String gitHubUsername;
  const LeaveFromTheWorkspaceEvent({required this.userId, required this.userRole, required this.workspaceId, required this.repoName, required this.gitHubUsername});

  @override
  List<Object?> get props => [userId, userRole, workspaceId, repoName, gitHubUsername];
}
