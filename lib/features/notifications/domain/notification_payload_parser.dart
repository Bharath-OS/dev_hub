import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';

class NotificationPayloadParser {
  const NotificationPayloadParser();

  NotificationRouteIntent? parse(Map<String, dynamic> data) {
    final type = (data['type'] ?? '').toString().trim();
    if (type.isEmpty) return null;

    final workspaceId = (data['workspaceId'] ?? data['workspace_id'] ?? '')
        .toString()
        .trim();
    final teamId = (data['teamId'] ?? data['team_id'] ?? '').toString().trim();
    final taskId = (data['taskId'] ?? data['task_id'] ?? '').toString().trim();
    final callId = (data['callId'] ?? data['call_id'] ?? '').toString().trim();
    final milestoneId = (data['milestoneId'] ?? data['milestone_id'] ?? '')
        .toString()
        .trim();

    return switch (type) {
      'incoming_call'
          when workspaceId.isNotEmpty &&
              teamId.isNotEmpty &&
              callId.isNotEmpty =>
        IncomingCallNotificationIntent(
          workspaceId: workspaceId,
          teamId: teamId,
          callId: callId,
        ),
      'chat_message' when workspaceId.isNotEmpty && teamId.isNotEmpty =>
        ChatNotificationIntent(
          workspaceId: workspaceId,
          teamId: teamId,
          taskId: taskId.isEmpty ? null : taskId,
        ),
      'task_assigned' || 'task_completed' || 'task_reopened' || 'issue_reopened'
          when workspaceId.isNotEmpty &&
              teamId.isNotEmpty &&
              taskId.isNotEmpty =>
        TaskNotificationIntent(
          workspaceId: workspaceId,
          teamId: teamId,
          taskId: taskId,
        ),
      'workspace_invitation' when workspaceId.isNotEmpty =>
        WorkspaceInvitationNotificationIntent(
          workspaceId: workspaceId,
          invitationId: (data['invitationId'] ?? '').toString(),
        ),
      'team_invitation' || 'member_added'
          when workspaceId.isNotEmpty && teamId.isNotEmpty =>
        TeamInvitationNotificationIntent(
          workspaceId: workspaceId,
          teamId: teamId,
        ),
      'stakeholder_invitation' when workspaceId.isNotEmpty =>
        StakeholderInvitationNotificationIntent(workspaceId: workspaceId),
      'announcement' when workspaceId.isNotEmpty =>
        AnnouncementNotificationIntent(workspaceId: workspaceId),
      'milestone_completed'
          when workspaceId.isNotEmpty && milestoneId.isNotEmpty =>
        MilestoneNotificationIntent(
          workspaceId: workspaceId,
          milestoneId: milestoneId,
        ),
      _ => UnhandledNotificationIntent(type),
    };
  }

  NotificationRouteIntent? parseFromFcmData(Map<String, String> data) {
    return parse(Map<String, dynamic>.from(data));
  }
}
