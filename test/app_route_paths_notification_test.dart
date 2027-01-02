import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chat intent maps to team chat path', () {
    expect(
      AppRoutePaths.locationForNotification(
        const ChatNotificationIntent(workspaceId: 'ws1', teamId: '9'),
      ),
      '/workspaces/ws1/teams/9/chat',
    );
  });

  test('task intent maps to task detail path', () {
    expect(
      AppRoutePaths.locationForNotification(
        const TaskNotificationIntent(
          workspaceId: 'ws1',
          teamId: '9',
          taskId: '42',
        ),
      ),
      '/workspaces/ws1/teams/9/tasks/42',
    );
  });

  test('workspace invitation opens workspaces home', () {
    expect(
      AppRoutePaths.locationForNotification(
        const WorkspaceInvitationNotificationIntent(
          workspaceId: 'ws1',
          invitationId: 'inv-1',
        ),
      ),
      AppRoutePaths.homeWorkspaces,
    );
  });

  test('milestone completion opens workspace milestones', () {
    expect(
      AppRoutePaths.locationForNotification(
        const MilestoneNotificationIntent(
          workspaceId: 'ws1',
          milestoneId: 'ms-1',
        ),
      ),
      '/workspaces/ws1/milestones',
    );
  });

  test('announcement opens the announcement channel', () {
    expect(
      AppRoutePaths.locationForNotification(
        const AnnouncementNotificationIntent(workspaceId: 'ws1'),
      ),
      '/workspaces/ws1/announcements',
    );
  });

  test('incoming call appends query for call id', () {
    final loc = AppRoutePaths.locationForNotification(
      const IncomingCallNotificationIntent(
        workspaceId: 'ws1',
        teamId: '9',
        callId: 'call-1',
      ),
    );
    expect(loc, contains('incomingCallId=call-1'));
  });
}
