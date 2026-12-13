import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/notifications/data/notification_deep_link_resolver.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_dispatcher.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';
import 'package:go_router/go_router.dart';

class GoRouterNotificationRouteDispatcher
    implements NotificationRouteDispatcher {
  GoRouterNotificationRouteDispatcher({
    required GoRouter router,
    required NotificationDeepLinkResolver resolver,
    required String firebaseUid,
  })  : _router = router,
        _resolver = resolver,
        _firebaseUid = firebaseUid;

  final GoRouter _router;
  final NotificationDeepLinkResolver _resolver;
  final String _firebaseUid;

  @override
  Future<void> dispatch(NotificationRouteIntent intent) async {
    switch (intent) {
      case IncomingCallNotificationIntent(
          :final workspaceId,
          :final teamId,
          :final callId,
        ):
        await _openIncomingCall(
          workspaceId: workspaceId,
          teamId: teamId,
          callId: callId,
        );
      case ChatNotificationIntent(
          :final workspaceId,
          :final teamId,
          :final taskId,
        ):
        await _openChat(
          workspaceId: workspaceId,
          teamId: teamId,
          taskId: taskId,
        );
      case TaskNotificationIntent(
          :final workspaceId,
          :final teamId,
          :final taskId,
        ):
        await _openChat(
          workspaceId: workspaceId,
          teamId: teamId,
          taskId: taskId,
        );
      case WorkspaceInvitationNotificationIntent(:final workspaceId):
        _router.push(AppRoutePaths.workspace(workspaceId));
      case TeamInvitationNotificationIntent(
          :final workspaceId,
          :final teamId,
        ):
        _router.push(
          AppRoutePaths.teamChat(workspaceId: workspaceId, teamId: teamId),
        );
      case UnhandledNotificationIntent():
        break;
    }
  }

  Future<void> _openIncomingCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  }) async {
    final call = await _resolver.loadCall(
      workspaceId: workspaceId,
      teamId: teamId,
      callId: callId,
    );
    if (call == null) return;
    await _router.push(
      AppRoutePaths.callIncoming,
      extra: CallRouteExtra(call: call, localFirebaseUid: _firebaseUid),
    );
  }

  Future<void> _openChat({
    required String workspaceId,
    required String teamId,
    String? taskId,
  }) async {
    await _router.push(
      AppRoutePaths.teamChat(workspaceId: workspaceId, teamId: teamId),
    );
    if (taskId == null || taskId.isEmpty) return;
    final task = await _resolver.loadTask(
      workspaceId: workspaceId,
      teamId: teamId,
      taskId: taskId,
    );
    if (task == null) return;
    final team = await _resolver.loadTeam(
      workspaceId: workspaceId,
      teamId: teamId,
    );
    if (team == null) return;
    await _router.push(
      AppRoutePaths.teamTaskDetail(
        workspaceId: workspaceId,
        teamId: teamId,
        taskId: taskId,
      ),
    );
  }
}