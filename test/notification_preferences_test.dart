import 'package:dev_hub/features/notifications/domain/notification_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fromUserFields defaults push enabled and no muted teams', () {
    final prefs = NotificationPreferences.fromUserFields(const {});
    expect(prefs.pushEnabled, isTrue);
    expect(prefs.mutedTeamChatKeys, isEmpty);
  });

  test('detects muted team chat key', () {
    const prefs = NotificationPreferences(mutedTeamChatKeys: {'ws1|teamA'});
    expect(prefs.isTeamChatMuted(workspaceId: 'ws1', teamId: 'teamA'), isTrue);
    expect(prefs.isTeamChatMuted(workspaceId: 'ws1', teamId: 'teamB'), isFalse);
  });

  test('toUserFields round trips muted keys', () {
    const prefs = NotificationPreferences(
      pushEnabled: false,
      mutedTeamChatKeys: {'ws|1'},
    );
    final restored = NotificationPreferences.fromUserFields(
      prefs.toUserFields(),
    );
    expect(restored.pushEnabled, isFalse);
    expect(restored.mutedTeamChatKeys, {'ws|1'});
  });

  test('allowsPayload blocks when push disabled', () {
    const prefs = NotificationPreferences(pushEnabled: false);
    expect(
      prefs.allowsPayload({
        'type': 'task_completed',
        'workspaceId': 'w',
        'teamId': '1',
        'taskId': '2',
      }),
      isFalse,
    );
    expect(
      prefs.allowsPayload({
        'type': 'incoming_call',
        'workspaceId': 'w',
        'teamId': '1',
        'callId': 'c',
      }),
      isTrue,
    );
  });

  test('allowsPayload suppresses muted team chat only', () {
    const prefs = NotificationPreferences(mutedTeamChatKeys: {'ws1|teamA'});
    expect(
      prefs.allowsPayload({
        'type': 'chat_message',
        'workspaceId': 'ws1',
        'teamId': 'teamA',
      }),
      isFalse,
    );
    expect(
      prefs.allowsPayload({
        'type': 'incoming_call',
        'workspaceId': 'ws1',
        'teamId': 'teamA',
        'callId': 'c',
      }),
      isTrue,
    );
    expect(
      prefs.allowsPayload({
        'type': 'chat_message',
        'workspaceId': 'ws1',
        'teamId': 'teamA',
        'taskId': '42',
      }),
      isTrue,
    );
  });

  test('toUserFields writes pushNotificationsEnabled for Cloud Functions', () {
    // Must match functions/notifications.py `_push_enabled` field name.
    const prefs = NotificationPreferences(pushEnabled: false);
    expect(
      prefs.toUserFields(),
      containsPair('pushNotificationsEnabled', false),
    );

    const enabled = NotificationPreferences(pushEnabled: true);
    expect(enabled.toUserFields()['pushNotificationsEnabled'], isTrue);
  });
}
