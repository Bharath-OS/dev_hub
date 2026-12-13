import 'package:dev_hub/features/notifications/domain/notification_payload_parser.dart';
import 'package:dev_hub/features/notifications/domain/notification_route_intent.dart'
    show ChatNotificationIntent, IncomingCallNotificationIntent, TaskNotificationIntent;
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = NotificationPayloadParser();

  test('parses chat_message with optional task id', () {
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

  test('parses task_assigned', () {
    final intent = parser.parse({
      'type': 'task_assigned',
      'workspaceId': 'ws1',
      'teamId': '3',
      'taskId': '99',
    });

    expect(intent, isA<TaskNotificationIntent>());
  });

  test('returns null when type missing', () {
    expect(parser.parse({'workspaceId': 'ws1'}), isNull);
  });

  test('parses incoming_call', () {
    final intent = parser.parse({
      'type': 'incoming_call',
      'workspaceId': 'ws1',
      'teamId': '3',
      'callId': 'call-9',
    });
    expect(intent, isA<IncomingCallNotificationIntent>());
  });
}