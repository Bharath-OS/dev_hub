/// Navigation target derived from an FCM data payload.
///
/// A go_router migration (feature 7) can implement [NotificationRouteDispatcher]
/// without changing parsing logic here.
sealed class NotificationRouteIntent {
  const NotificationRouteIntent();

  String get analyticsType;
}

class ChatNotificationIntent extends NotificationRouteIntent {
  final String workspaceId;
  final String teamId;
  final String? taskId;

  const ChatNotificationIntent({
    required this.workspaceId,
    required this.teamId,
    this.taskId,
  });

  @override
  String get analyticsType => 'chat_message';
}

class TaskNotificationIntent extends NotificationRouteIntent {
  final String workspaceId;
  final String teamId;
  final String taskId;

  const TaskNotificationIntent({
    required this.workspaceId,
    required this.teamId,
    required this.taskId,
  });

  @override
  String get analyticsType => 'task';
}

class WorkspaceInvitationNotificationIntent extends NotificationRouteIntent {
  final String workspaceId;
  final String invitationId;

  const WorkspaceInvitationNotificationIntent({
    required this.workspaceId,
    required this.invitationId,
  });

  @override
  String get analyticsType => 'workspace_invitation';
}

class TeamInvitationNotificationIntent extends NotificationRouteIntent {
  final String workspaceId;
  final String teamId;

  const TeamInvitationNotificationIntent({
    required this.workspaceId,
    required this.teamId,
  });

  @override
  String get analyticsType => 'team_invitation';
}

class StakeholderInvitationNotificationIntent extends NotificationRouteIntent {
  final String workspaceId;

  const StakeholderInvitationNotificationIntent({required this.workspaceId});

  @override
  String get analyticsType => 'stakeholder_invitation';
}

class IncomingCallNotificationIntent extends NotificationRouteIntent {
  final String workspaceId;
  final String teamId;
  final String callId;

  const IncomingCallNotificationIntent({
    required this.workspaceId,
    required this.teamId,
    required this.callId,
  });

  @override
  String get analyticsType => 'incoming_call';
}

class MilestoneNotificationIntent extends NotificationRouteIntent {
  final String workspaceId;
  final String milestoneId;

  const MilestoneNotificationIntent({
    required this.workspaceId,
    required this.milestoneId,
  });

  @override
  String get analyticsType => 'milestone_completed';
}

class AnnouncementNotificationIntent extends NotificationRouteIntent {
  final String workspaceId;

  const AnnouncementNotificationIntent({required this.workspaceId});

  @override
  String get analyticsType => 'announcement';
}

class UnhandledNotificationIntent extends NotificationRouteIntent {
  final String rawType;

  const UnhandledNotificationIntent(this.rawType);

  @override
  String get analyticsType => rawType;
}
