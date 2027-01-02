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
    this.onIncomingCallClaimed,
    this.onIncomingCallClaimReleased,
    this.onIncomingCallOpenFailed,
    this.onIncomingCallMissing,
    this.onMissingTarget,
  });

  final GoRouter router;
  final NotificationDeepLinkResolver resolver;
  final String firebaseUid;

  /// Dedupe with the app-wide incoming listener / active call UI.
  final bool Function(String callId)? shouldSuppressIncoming;

  /// Mark call handled immediately when the push is received (before load).
  final void Function(String callId)? onIncomingCallClaimed;

  /// Release claim if the call doc cannot be loaded.
  final void Function(String callId)? onIncomingCallClaimReleased;

  /// Surface load failures after releasing the claim.
  final void Function(Object error)? onIncomingCallOpenFailed;

  /// Call doc missing (ended / deleted) after releasing the claim.
  final void Function()? onIncomingCallMissing;

  /// Target document is gone or unreadable.
  final void Function(String message)? onMissingTarget;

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
        await _openWorkspaceInvitation(workspaceId);
      case TeamInvitationNotificationIntent(:final workspaceId, :final teamId):
        await _openTeamChat(workspaceId: workspaceId, teamId: teamId);
      case StakeholderInvitationNotificationIntent(:final workspaceId):
        router.push(AppRoutePaths.workspaceStakeholders(workspaceId));
      case AnnouncementNotificationIntent(:final workspaceId):
        await _openAnnouncement(workspaceId);
      case MilestoneNotificationIntent(:final workspaceId, :final milestoneId):
        await _openMilestone(
          workspaceId: workspaceId,
          milestoneId: milestoneId,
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
    if (shouldSuppressIncoming?.call(callId) == true) return;
    // Occupy / dedupe immediately so the Firestore host cannot double-open
    // while we await the call document.
    onIncomingCallClaimed?.call(callId);
    try {
      final call = await resolver.loadCall(
        workspaceId: workspaceId,
        teamId: teamId,
        callId: callId,
      );
      if (call == null) {
        onIncomingCallClaimReleased?.call(callId);
        onIncomingCallMissing?.call();
        return;
      }
      unawaited(
        router.push(
          AppRoutePaths.callIncoming,
          extra: CallRouteExtra(call: call, localFirebaseUid: firebaseUid),
        ),
      );
    } catch (error) {
      onIncomingCallClaimReleased?.call(callId);
      onIncomingCallOpenFailed?.call(error);
    }
  }

  Future<void> _openChat({
    required String workspaceId,
    required String teamId,
    String? taskId,
  }) async {
    final team = await resolver.loadTeam(
      workspaceId: workspaceId,
      teamId: teamId,
    );
    if (team == null) {
      onMissingTarget?.call('That team chat is no longer available.');
      return;
    }
    if (taskId != null && taskId.isNotEmpty) {
      final task = await resolver.loadTask(
        workspaceId: workspaceId,
        teamId: teamId,
        taskId: taskId,
      );
      if (task == null) {
        onMissingTarget?.call('That task is no longer available.');
        return;
      }
    }
    unawaited(
      router.push(
        AppRoutePaths.teamChat(workspaceId: workspaceId, teamId: teamId),
      ),
    );
    if (taskId == null || taskId.isEmpty) return;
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

  Future<void> _openTeamChat({
    required String workspaceId,
    required String teamId,
  }) {
    return _openChat(workspaceId: workspaceId, teamId: teamId);
  }

  Future<void> _openWorkspaceInvitation(String workspaceId) async {
    try {
      final workspace = await resolver.loadWorkspace(workspaceId);
      if (workspace == null) {
        router.go(AppRoutePaths.homeWorkspaces);
        return;
      }
      router.push(AppRoutePaths.workspace(workspaceId));
    } catch (_) {
      router.go(AppRoutePaths.homeWorkspaces);
    }
  }

  Future<void> _openMilestone({
    required String workspaceId,
    required String milestoneId,
  }) async {
    try {
      final workspace = await resolver.loadWorkspace(workspaceId);
      final milestone = await resolver.loadMilestone(
        workspaceId: workspaceId,
        milestoneId: milestoneId,
      );
      if (workspace == null || milestone == null) {
        onMissingTarget?.call('That milestone is no longer available.');
        return;
      }
      router.push(
        AppRoutePaths.workspaceMilestones(workspaceId),
        extra: WorkspaceScopedRouteExtra(workspace),
      );
    } catch (_) {
      onMissingTarget?.call('That milestone is no longer available.');
    }
  }

  Future<void> _openAnnouncement(String workspaceId) async {
    try {
      final workspace = await resolver.loadWorkspace(workspaceId);
      if (workspace == null) {
        onMissingTarget?.call('That workspace is no longer available.');
        return;
      }
      router.push(
        AppRoutePaths.announcementChat(workspaceId),
        extra: WorkspaceScopedRouteExtra(workspace),
      );
    } catch (_) {
      onMissingTarget?.call('That workspace is no longer available.');
    }
  }
}
