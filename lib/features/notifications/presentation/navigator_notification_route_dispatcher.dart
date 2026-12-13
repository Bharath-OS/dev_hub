import 'package:dev_hub/features/notifications/data/notification_deep_link_resolver.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_dispatcher.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';
import 'package:dev_hub/features/calls/presentation/services/team_call_starter.dart';
import 'package:dev_hub/features/task_management/presentation/task_detail_screen.dart';
import 'package:dev_hub/features/teams_management/presentation/pages/team_chat_screen.dart';
import 'package:dev_hub/features/workspace/presentation/workspace_detail_screen.dart';
import 'package:flutter/material.dart';

class NavigatorNotificationRouteDispatcher implements NotificationRouteDispatcher {
  NavigatorNotificationRouteDispatcher({
    required GlobalKey<NavigatorState> navigatorKey,
    required NotificationDeepLinkResolver resolver,
    required String githubUsername,
    required String githubId,
    required String firebaseUid,
  })  : _navigatorKey = navigatorKey,
        _resolver = resolver,
        _githubUsername = githubUsername,
        _githubId = githubId,
        _firebaseUid = firebaseUid;

  final GlobalKey<NavigatorState> _navigatorKey;
  final NotificationDeepLinkResolver _resolver;
  final String _githubUsername;
  final String _githubId;
  final String _firebaseUid;

  NavigatorState? get _nav => _navigatorKey.currentState;

  @override
  Future<void> dispatch(NotificationRouteIntent intent) async {
    final nav = _nav;
    if (nav == null) return;

    switch (intent) {
      case ChatNotificationIntent(:final workspaceId, :final teamId, :final taskId):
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
    final call = await _resolver.loadCall(
      workspaceId: workspaceId,
      teamId: teamId,
      callId: callId,
    );
    if (call == null || !nav.mounted) return;
    await TeamCallStarter.openIncoming(
      context: nav.context,
      call: call,
      localFirebaseUid: _firebaseUid,
    );
  }

  Future<void> _openWorkspace(NavigatorState nav, String workspaceId) async {
    final workspace = await _resolver.loadWorkspace(workspaceId);
    if (workspace == null) return;
    nav.push(
      MaterialPageRoute(
        builder: (_) => WorkspaceDetailScreen(
          workspaceId: workspace.id,
          userId: _githubId,
          gitHubUsername: _githubUsername,
        ),
      ),
    );
  }

  Future<void> _openChat(
    NavigatorState nav, {
    required String workspaceId,
    required String teamId,
    String? taskId,
  }) async {
    final workspace = await _resolver.loadWorkspace(workspaceId);
    final team = await _resolver.loadTeam(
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
    final task = await _resolver.loadTask(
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
          githubUsername: _githubUsername,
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