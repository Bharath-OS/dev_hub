import 'dart:async';

import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/notifications/domain/notification_deep_link_resolver.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_dispatcher.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';
import 'package:go_router/go_router.dart';

class GoRouterNotificationRouteDispatcher
    implements NotificationRouteDispatcher {
  GoRouterNotificationRouteDispatcher({
    required this.router,
    required this.resolver,
    required this.firebaseUid,
    this.shouldSuppressIncoming,
  });

  final GoRouter router;
  final NotificationDeepLinkResolver resolver;
  final String firebaseUid;

  /// Dedupe with the app-wide incoming listener / active call UI.
  final bool Function(String callId)? shouldSuppressIncoming;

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
        router.push(AppRoutePaths.workspace(workspaceId));
      case TeamInvitationNotificationIntent(:final workspaceId, :final teamId):
        router.push(
          AppRoutePaths.teamChat(workspaceId: workspaceId, teamId: teamId),
        );
      case StakeholderInvitationNotificationIntent(:final workspaceId):
        router.push(AppRoutePaths.workspaceStakeholders(workspaceId));
      case UnhandledNotificationIntent():
        break;
    }
  }

  Future<void> _openIncomingCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  }) async {
    if (shouldSuppressIncoming?.call(callId) == true) return;
    final call = await resolver.loadCall(
      workspaceId: workspaceId,
      teamId: teamId,
      callId: callId,
    );
    if (call == null) return;
    // Re-check after await — host may have opened the same call.
    if (shouldSuppressIncoming?.call(callId) == true) return;
    unawaited(
      router.push(
        AppRoutePaths.callIncoming,
        extra: CallRouteExtra(call: call, localFirebaseUid: firebaseUid),
      ),
    );
  }

  Future<void> _openChat({
    required String workspaceId,
    required String teamId,
    String? taskId,
  }) async {
    unawaited(
      router.push(
        AppRoutePaths.teamChat(workspaceId: workspaceId, teamId: teamId),
      ),
    );
    if (taskId == null || taskId.isEmpty) return;
    final task = await resolver.loadTask(
      workspaceId: workspaceId,
      teamId: teamId,
      taskId: taskId,
    );
    if (task == null) return;
    final team = await resolver.loadTeam(
      workspaceId: workspaceId,
      teamId: teamId,
    );
    if (team == null) return;
    unawaited(
      router.push(
        AppRoutePaths.teamTaskDetail(
          workspaceId: workspaceId,
          teamId: teamId,
          taskId: taskId,
        ),
      ),
    );
  }
}
