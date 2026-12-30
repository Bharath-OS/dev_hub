import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/membership/bloc/watch_members_bloc/watch_members_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Resolves task permissions for the signed-in user from the app blocs.
final class TaskPermissions {
  TaskPermissions._();

  static const deniedMessage =
      'Only the assignee, a team lead or a workspace admin can edit this task.';

  /// Loads [workspaceId]'s members unless they are loaded or on the way, so
  /// role checks never rely on another workspace's list.
  static void ensureMembers(BuildContext context, String workspaceId) {
    final bloc = context.read<WatchMembersBloc>();
    final state = bloc.state;
    final active = state is MembersLoaded || state is MembersLoadingState;
    if (active && !state.isForOtherWorkspace(workspaceId)) return;
    bloc.add(WatchAllMembersEvent(workspaceId));
  }

  static List<MemberEntity> members(BuildContext context, String workspaceId) {
    final state = context.read<WatchMembersBloc>().state;
    if (state is! MembersLoaded || state.isForOtherWorkspace(workspaceId)) {
      return const [];
    }
    return state.members;
  }

  static WorkspaceEntity? workspace(BuildContext context, String workspaceId) {
    final state = context.read<WorkspaceBloc>().state;
    if (state is! WorkspaceDisplayState) return null;
    for (final ws in state.workspaces) {
      if (ws.id == workspaceId) return ws;
    }
    return null;
  }

  /// Rebuilds the calling widget when roles or workspaces change.
  static void watch(BuildContext context) {
    context.watch<WatchMembersBloc>();
    context.watch<WorkspaceBloc>();
  }

  static bool canEdit(
    BuildContext context, {
    required TeamEntity team,
    required TasksEntity task,
    String? githubUsername,
  }) {
    final auth = context.read<AuthBloc>().state;
    final user = auth is AuthenticatedState ? auth.user : null;
    final username = (githubUsername == null || githubUsername.isEmpty)
        ? (user?.githubUsername ?? '')
        : githubUsername;
    if (AccessControl.canUpdateTask(task: task, githubUsername: username)) {
      return true;
    }
    return AccessControl.canEditOrCompleteTask(
      task: task,
      team: team,
      githubId: user == null ? '' : user.githubId.toString(),
      githubUsername: username,
      workspace: workspace(context, team.workspaceId),
      members: members(context, team.workspaceId),
    );
  }

  /// Like [canEdit], but tells the user when the edit is refused.
  static bool ensureCanEdit(
    BuildContext context, {
    required TeamEntity team,
    required TasksEntity task,
    String? githubUsername,
  }) {
    if (canEdit(
      context,
      team: team,
      task: task,
      githubUsername: githubUsername,
    )) {
      return true;
    }
    showAppError(context, null, message: deniedMessage);
    return false;
  }
}
