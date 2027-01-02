import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

extension AppNavigation on BuildContext {
  /// Pops when there is a stack entry; otherwise goes to [fallbackLocation]
  /// so deep-linked / reloaded nested routes still have a working Back.
  void popOrGo(String fallbackLocation) {
    if (canPop()) {
      pop();
    } else {
      go(fallbackLocation);
    }
  }

  void goAuth() => go(AppRoutePaths.auth);

  void goHome() => go(AppRoutePaths.homeWorkspaces);

  void goChooseOrg(UserEntity user) =>
      go(AppRoutePaths.chooseOrg, extra: ChooseOrgRouteExtra(user));

  void pushChooseOrg(UserEntity user) =>
      push(AppRoutePaths.chooseOrg, extra: ChooseOrgRouteExtra(user));

  void goNoOrganization(UserEntity user) =>
      go(AppRoutePaths.noOrganization, extra: NoOrganizationRouteExtra(user));

  void goMemberOnly({required UserEntity user, GitHubOrgInfo? selectedOrg}) =>
      go(
        AppRoutePaths.memberOnly,
        extra: MemberOnlyRouteExtra(user: user, selectedOrg: selectedOrg),
      );

  void openWorkspace(String workspaceId) =>
      push(AppRoutePaths.workspace(workspaceId));

  void openWorkspaceInfo(WorkspaceEntity workspace) => push(
    AppRoutePaths.workspaceInfo(workspace.id),
    extra: WorkspaceScopedRouteExtra(workspace),
  );

  void openWorkspaceMilestones(WorkspaceEntity workspace) => push(
    AppRoutePaths.workspaceMilestones(workspace.id),
    extra: WorkspaceScopedRouteExtra(workspace),
  );

  void openWorkspaceStakeholders(WorkspaceEntity workspace) => push(
    AppRoutePaths.workspaceStakeholders(workspace.id),
    extra: WorkspaceScopedRouteExtra(workspace),
  );

  void openGitHubAppSettings(String workspaceId) =>
      push(AppRoutePaths.workspaceGitHubApp(workspaceId));

  void openAnnouncementChat(WorkspaceEntity workspace) => push(
    AppRoutePaths.announcementChat(workspace.id),
    extra: WorkspaceScopedRouteExtra(workspace),
  );

  void openAnnouncementInfo(WorkspaceEntity workspace) => push(
    AppRoutePaths.announcementInfo(workspace.id),
    extra: WorkspaceScopedRouteExtra(workspace),
  );

  void openTeamChat({required TeamEntity team, WorkspaceEntity? workspace}) =>
      push(
        AppRoutePaths.teamChat(
          workspaceId: team.workspaceId,
          teamId: team.id.toString(),
        ),
        extra: TeamChatRouteExtra(team: team, workspace: workspace),
      );

  Future<Object?> openTeamInfo({
    required TeamEntity team,
    required WorkspaceEntity workspace,
  }) => push(
    AppRoutePaths.teamInfo(
      workspaceId: team.workspaceId,
      teamId: team.id.toString(),
    ),
    extra: TeamScopedRouteExtra(team: team, workspace: workspace),
  );

  void openTeamTasks({
    required TeamEntity team,
    WorkspaceEntity? workspace,
    required String githubUsername,
    bool initialBoardView = false,
  }) => push(
    AppRoutePaths.teamTasks(
      workspaceId: team.workspaceId,
      teamId: team.id.toString(),
    ),
    extra: TeamScopedRouteExtra(
      team: team,
      workspace: workspace,
      initialBoardView: initialBoardView,
    ),
  );

  Future<void> openTaskDetail({
    required TeamEntity team,
    required TasksEntity task,
    required String githubUsername,
  }) => push(
    AppRoutePaths.teamTaskDetail(
      workspaceId: team.workspaceId,
      teamId: team.id.toString(),
      taskId: task.id,
    ),
    extra: TaskDetailRouteExtra(
      team: team,
      task: task,
      githubUsername: githubUsername,
    ),
  );

  Future<void> openOutgoingCall({
    required TeamCallEntity call,
    required String localFirebaseUid,
  }) => push(
    AppRoutePaths.callOutgoing,
    extra: CallRouteExtra(call: call, localFirebaseUid: localFirebaseUid),
  );

  Future<void> openIncomingCall({
    required TeamCallEntity call,
    required String localFirebaseUid,
  }) => push(
    AppRoutePaths.callIncoming,
    extra: CallRouteExtra(call: call, localFirebaseUid: localFirebaseUid),
  );

  void openActiveCall({
    required TeamCallEntity call,
    required String localFirebaseUid,
  }) => pushReplacement(
    AppRoutePaths.callActive,
    extra: CallRouteExtra(call: call, localFirebaseUid: localFirebaseUid),
  );

  void openImageViewer(String imageUrl) =>
      push(AppRoutePaths.mediaImage, extra: ImageViewerRouteExtra(imageUrl));
}
