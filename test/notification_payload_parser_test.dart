import 'package:dev_hub/features/notifications/domain/notification_payload_parser.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = NotificationPayloadParser();

  group('chat_message', () {
    test('parses with optional task id', () {
      final intent = parser.parse({
        'type': 'chat_message',
        'workspaceId': 'ws1',
        'teamId': '7',
        'taskId': 'issue-1',
      });

      expect(intent, isA<ChatNotificationIntent>());
      final chat = intent! as ChatNotificationIntent;
      expect(chat.workspaceId, 'ws1');
      expect(chat.teamId, '7');
      expect(chat.taskId, 'issue-1');
    });

    test('accepts snake_case ids', () {
      final intent = parser.parse({
        'type': 'chat_message',
        'workspace_id': 'ws-snake',
        'team_id': '3',
      });
      expect(intent, isA<ChatNotificationIntent>());
      final chat = intent! as ChatNotificationIntent;
      expect(chat.workspaceId, 'ws-snake');
      expect(chat.teamId, '3');
    });

    test('missing team yields unhandled', () {
      final intent = parser.parse({
        'type': 'chat_message',
        'workspaceId': 'ws1',
      });
      expect(intent, isA<UnhandledNotificationIntent>());
    });
  });

  group('task notifications', () {
    test('parses task_assigned', () {
      final intent = parser.parse({
        'type': 'task_assigned',
        'workspaceId': 'ws1',
        'teamId': '3',
        'taskId': '99',
      });
      expect(intent, isA<TaskNotificationIntent>());
      final task = intent! as TaskNotificationIntent;
      expect(task.workspaceId, 'ws1');
      expect(task.teamId, '3');
      expect(task.taskId, '99');
    });

    test('parses task_completed', () {
      final intent = parser.parse({
        'type': 'task_completed',
        'workspaceId': 'ws1',
        'teamId': '3',
        'taskId': '99',
      });
      expect(intent, isA<TaskNotificationIntent>());
    });

    test('parses task_reopened as task route', () {
      final intent = parser.parse({
        'type': 'task_reopened',
        'workspaceId': 'ws1',
        'teamId': '3',
        'taskId': '99',
      });
      expect(intent, isA<TaskNotificationIntent>());
    });

    test('parses issue_reopened as task route', () {
      final intent = parser.parse({
        'type': 'issue_reopened',
        'workspaceId': 'ws1',
        'teamId': '3',
        'taskId': '99',
      });
      expect(intent, isA<TaskNotificationIntent>());
    });

    test('missing taskId is unhandled', () {
      final intent = parser.parse({
        'type': 'task_completed',
        'workspaceId': 'ws1',
        'teamId': '3',
      });
      expect(intent, isA<UnhandledNotificationIntent>());
    });
  });

  group('invitations', () {
    test('parses workspace_invitation', () {
      final intent = parser.parse({
        'type': 'workspace_invitation',
        'workspaceId': 'ws1',
        'invitationId': 'inv-1',
      });
      expect(intent, isA<WorkspaceInvitationNotificationIntent>());
    });

    test('parses team_invitation', () {
      final intent = parser.parse({
        'type': 'team_invitation',
        'workspaceId': 'ws1',
        'teamId': '5',
      });
      expect(intent, isA<TeamInvitationNotificationIntent>());
    });

    test('parses member_added alias', () {
      final intent = parser.parse({
        'type': 'member_added',
        'workspaceId': 'ws1',
        'teamId': '5',
      });
      expect(intent, isA<TeamInvitationNotificationIntent>());
    });

    test('parses stakeholder_invitation', () {
      final intent = parser.parse({
        'type': 'stakeholder_invitation',
        'workspaceId': 'ws1',
      });
      expect(intent, isA<StakeholderInvitationNotificationIntent>());
    });
  });

  group('calls', () {
    test('parses incoming_call', () {
      final intent = parser.parse({
        'type': 'incoming_call',
        'workspaceId': 'ws1',
        'teamId': '3',
        'callId': 'call-9',
      });
      expect(intent, isA<IncomingCallNotificationIntent>());
      final call = intent! as IncomingCallNotificationIntent;
      expect(call.workspaceId, 'ws1');
      expect(call.teamId, '3');
      expect(call.callId, 'call-9');
    });

    test('parses incoming_call snake_case call id', () {
      final intent = parser.parse({
        'type': 'incoming_call',
        'workspaceId': 'ws1',
        'teamId': '3',
        'call_id': 'call-9',
      });
      expect(intent, isA<IncomingCallNotificationIntent>());
    });
  });

  test('parses announcement', () {
    final intent = parser.parse({'type': 'announcement', 'workspaceId': 'ws1'});
    expect(intent, isA<AnnouncementNotificationIntent>());
    expect((intent! as AnnouncementNotificationIntent).workspaceId, 'ws1');
  });

  test('parses milestone_completed', () {
    final intent = parser.parse({
      'type': 'milestone_completed',
      'workspaceId': 'ws1',
      'milestoneId': 'ms-1',
    });
    expect(intent, isA<MilestoneNotificationIntent>());
    final milestone = intent! as MilestoneNotificationIntent;
    expect(milestone.workspaceId, 'ws1');
    expect(milestone.milestoneId, 'ms-1');
  });

  test('returns null when type missing', () {
    expect(parser.parse({'workspaceId': 'ws1'}), isNull);
  });

  test('parseFromFcmData accepts string map', () {
    final intent = parser.parseFromFcmData({
      'type': 'chat_message',
      'workspaceId': 'ws1',
      'teamId': '1',
    });
    expect(intent, isA<ChatNotificationIntent>());
  });

  test('unknown type becomes UnhandledNotificationIntent', () {
    final intent = parser.parse({'type': 'future_type', 'workspaceId': 'x'});
    expect(intent, isA<UnhandledNotificationIntent>());
    expect((intent as UnhandledNotificationIntent).rawType, 'future_type');
  });

  test('malformed nested values do not throw', () {
    expect(
      () => parser.parse({
        'type': 'chat_message',
        'workspaceId': 123,
        'teamId': true,
      }),
      returnsNormally,
    );
    final intent = parser.parse({
      'type': 'chat_message',
      'workspaceId': 123,
      'teamId': true,
    });
    expect(intent, isA<ChatNotificationIntent>());
  });
}
