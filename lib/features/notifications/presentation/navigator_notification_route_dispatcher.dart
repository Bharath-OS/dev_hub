import 'package:dev_hub/features/notifications/domain/notification_deep_link_resolver.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_dispatcher.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';
import 'package:dev_hub/features/calls/presentation/services/team_call_starter.dart';
import 'package:dev_hub/features/task_management/presentation/task_detail_screen.dart';
import 'package:dev_hub/features/teams_management/presentation/pages/team_chat_screen.dart';
import 'package:dev_hub/features/milestone/presentation/milestone_list_screen.dart';
import 'package:dev_hub/features/stakeholders/presentation/pages/workspace_stakeholders_screen.dart';
import 'package:dev_hub/features/workspace/presentation/workspace_detail_screen.dart';
import 'package:material_ui/material_ui.dart';

class NavigatorNotificationRouteDispatcher
    implements NotificationRouteDispatcher {
  NavigatorNotificationRouteDispatcher({
    required this.navigatorKey,
    required this.resolver,
    required this.githubUsername,
    required this.githubId,
    required this.firebaseUid,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final NotificationDeepLinkResolver resolver;
  final String githubUsername;
  final String githubId;
  final String firebaseUid;

  NavigatorState? get _nav => navigatorKey.currentState;

  @override
  Future<void> dispatch(NotificationRouteIntent intent) async {
    final nav = _nav;
    if (nav == null) return;

    switch (intent) {
      case ChatNotificationIntent(
        :final workspaceId,
        :final teamId,
        :final taskId,
      ):
        await _openChat(
          nav,
          workspaceId: workspaceId,
          teamId: teamId,
          taskId: taskId,
        );
      case TaskNotificationIntent(
        :final workspaceId,
        :final teamId,
        :final taskId,
      ):
        await _openTask(
          nav,
          workspaceId: workspaceId,
          teamId: teamId,
          taskId: taskId,
        );
      case WorkspaceInvitationNotificationIntent(:final workspaceId):
        await _openWorkspace(nav, workspaceId);
      case TeamInvitationNotificationIntent(:final workspaceId, :final teamId):
        await _openChat(
          nav,
          workspaceId: workspaceId,
          teamId: teamId,
          taskId: null,
        );
      case StakeholderInvitationNotificationIntent(:final workspaceId):
        await _openStakeholders(nav, workspaceId);
      case AnnouncementNotificationIntent(:final workspaceId):
        await _openWorkspace(nav, workspaceId);
      case MilestoneNotificationIntent(:final workspaceId, :final milestoneId):
        await _openMilestone(
          nav,
          workspaceId: workspaceId,
          milestoneId: milestoneId,
        );
      case IncomingCallNotificationIntent(
        :final workspaceId,
        :final teamId,
        :final callId,
      ):
        await _openIncomingCall(
          nav,
          workspaceId: workspaceId,
          teamId: teamId,
          callId: callId,
        );
      case UnhandledNotificationIntent():
        break;
    }
  }

  Future<void> _openIncomingCall(
    NavigatorState nav, {
    required String workspaceId,
    required String teamId,
    required String callId,
  }) async {
    final call = await resolver.loadCall(
      workspaceId: workspaceId,
      teamId: teamId,
      callId: callId,
    );
    if (call == null || !nav.mounted) return;
    await TeamCallStarter.openIncoming(
      context: nav.context,
      call: call,
      localFirebaseUid: firebaseUid,
    );
  }

  Future<void> _openMilestone(
    NavigatorState nav, {
    required String workspaceId,
    required String milestoneId,
  }) async {
    final workspace = await resolver.loadWorkspace(workspaceId);
    final milestone = await resolver.loadMilestone(
      workspaceId: workspaceId,
      milestoneId: milestoneId,
    );
    if (workspace == null || milestone == null || !nav.mounted) return;
    nav.push(
      MaterialPageRoute(
        builder: (_) => MilestoneListScreen(workspace: workspace),
      ),
    );
  }

  Future<void> _openWorkspace(NavigatorState nav, String workspaceId) async {
    final workspace = await resolver.loadWorkspace(workspaceId);
    if (workspace == null) return;
    nav.push(
      MaterialPageRoute(
        builder: (_) => WorkspaceDetailScreen(
          workspaceId: workspace.id,
          userId: githubId,
          gitHubUsername: githubUsername,
        ),
      ),
    );
  }

  Future<void> _openStakeholders(NavigatorState nav, String workspaceId) async {
    final workspace = await resolver.loadWorkspace(workspaceId);
    if (workspace == null) return;
    nav.push(
      MaterialPageRoute(
        builder: (_) => WorkspaceStakeholdersScreen(workspace: workspace),
      ),
    );
  }

  Future<void> _openChat(
    NavigatorState nav, {
    required String workspaceId,
    required String teamId,
    String? taskId,
  }) async {
    final workspace = await resolver.loadWorkspace(workspaceId);
    final team = await resolver.loadTeam(
      workspaceId: workspaceId,
      teamId: teamId,
    );
    if (workspace == null || team == null) return;

    await nav.push(
      MaterialPageRoute(
        builder: (_) => TeamChatScreen(team: team, workspace: workspace),
      ),
    );

    if (taskId == null || taskId.isEmpty) return;
    final task = await resolver.loadTask(
      workspaceId: workspaceId,
      teamId: teamId,
      taskId: taskId,
    );
    if (task == null || !nav.mounted) return;
    nav.push(
      MaterialPageRoute(
        builder: (_) => TaskDetailScreen(
          team: team,
          task: task,
          githubUsername: githubUsername,
        ),
      ),
    );
  }

  Future<void> _openTask(
    NavigatorState nav, {
    required String workspaceId,
    required String teamId,
    required String taskId,
  }) async {
    await _openChat(
      nav,
      workspaceId: workspaceId,
      teamId: teamId,
      taskId: taskId,
    );
  }
}
