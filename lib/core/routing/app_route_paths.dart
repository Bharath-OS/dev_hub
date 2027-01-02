import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';

/// Central path table for [GoRouter]. Keep paths stable for deep links and tests.
abstract final class AppRoutePaths {
  static const splash = '/splash';
  static const auth = '/auth';
  static const chooseOrg = '/choose-org';
  static const noOrganization = '/no-organization';
  static const memberOnly = '/member-only';

  static const homeWorkspaces = '/home/workspaces';
  static const homeTasks = '/home/tasks';
  static const homeCalls = '/home/calls';
  static const homeProfile = '/home/profile';
  static const subscriptionManage = '/home/profile/subscription';

  static const callOutgoing = '/call/outgoing';
  static const callIncoming = '/call/incoming';
  static const callActive = '/call/active';

  static const mediaImage = '/media/image';

  static String workspace(String workspaceId) => '/workspaces/$workspaceId';

  static String workspaceInfo(String workspaceId) =>
      '/workspaces/$workspaceId/info';

  static String workspaceMilestones(String workspaceId) =>
      '/workspaces/$workspaceId/milestones';

  static String workspaceStakeholders(String workspaceId) =>
      '/workspaces/$workspaceId/stakeholders';

  static String workspaceGitHubApp(String workspaceId) =>
      '/workspaces/$workspaceId/github-app';

  static String announcementChat(String workspaceId) =>
      '/workspaces/$workspaceId/announcements';

  static String announcementInfo(String workspaceId) =>
      '/workspaces/$workspaceId/announcements/info';

  static String teamChat({
    required String workspaceId,
    required String teamId,
  }) => '/workspaces/$workspaceId/teams/$teamId/chat';

  static String teamInfo({
    required String workspaceId,
    required String teamId,
  }) => '/workspaces/$workspaceId/teams/$teamId/info';

  static String teamTasks({
    required String workspaceId,
    required String teamId,
  }) => '/workspaces/$workspaceId/teams/$teamId/tasks';

  static String teamTaskDetail({
    required String workspaceId,
    required String teamId,
    required String taskId,
  }) => '/workspaces/$workspaceId/teams/$teamId/tasks/$taskId';

  static bool isAuthFlowPath(String path) {
    return path == splash ||
        path == auth ||
        path == chooseOrg ||
        path == noOrganization ||
        path.startsWith(memberOnly);
  }

  static bool isProtectedPath(String path) {
    if (path.startsWith('/home') ||
        path.startsWith('/workspaces') ||
        path.startsWith('/call') ||
        path.startsWith('/media')) {
      return true;
    }
    return false;
  }

  /// Maps push notification intents to router locations.
  static String? locationForNotification(NotificationRouteIntent intent) {
    switch (intent) {
      case ChatNotificationIntent(
        :final workspaceId,
        :final teamId,
        :final taskId,
      ):
        if (taskId != null && taskId.isNotEmpty) {
          return teamTaskDetail(
            workspaceId: workspaceId,
            teamId: teamId,
            taskId: taskId,
          );
        }
        return teamChat(workspaceId: workspaceId, teamId: teamId);
      case TaskNotificationIntent(
        :final workspaceId,
        :final teamId,
        :final taskId,
      ):
        return teamTaskDetail(
          workspaceId: workspaceId,
          teamId: teamId,
          taskId: taskId,
        );
      case WorkspaceInvitationNotificationIntent():
        return homeWorkspaces;
      case AnnouncementNotificationIntent(:final workspaceId):
        return announcementChat(workspaceId);
      case MilestoneNotificationIntent(:final workspaceId):
        return workspaceMilestones(workspaceId);
      case TeamInvitationNotificationIntent(:final workspaceId, :final teamId):
        return teamChat(workspaceId: workspaceId, teamId: teamId);
      case StakeholderInvitationNotificationIntent(:final workspaceId):
        return workspaceStakeholders(workspaceId);
      case IncomingCallNotificationIntent(
        :final workspaceId,
        :final teamId,
        :final callId,
      ):
        return '${teamChat(workspaceId: workspaceId, teamId: teamId)}'
            '?incomingCallId=$callId';
      case UnhandledNotificationIntent():
        return null;
    }
  }
}
