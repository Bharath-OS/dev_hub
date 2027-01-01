import 'package:dev_hub/features/notifications/data/user_notification_inbox_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryInbox extends UserNotificationInboxDatasource {
  final List<InboxNotification> items;

  _MemoryInbox(this.items);

  @override
  Stream<List<InboxNotification>> watch(String uid) => Stream.value(items);

  @override
  Future<void> markRead({
    required String uid,
    required String notificationId,
  }) async {
    final index = items.indexWhere((item) => item.id == notificationId);
    if (index < 0) return;
    final current = items[index];
    items[index] = InboxNotification(
      id: current.id,
      type: current.type,
      title: current.title,
      body: current.body,
      workspaceId: current.workspaceId,
      teamId: current.teamId,
      taskId: current.taskId,
      milestoneId: current.milestoneId,
      callId: current.callId,
      messageId: current.messageId,
      read: true,
      createdAt: current.createdAt,
    );
  }
}

void main() {
  test('marking an inbox item read clears it from the unread count', () async {
    final inbox = _MemoryInbox([
      InboxNotification(
        id: 'n1',
        type: 'task_assigned',
        title: 'New task assigned',
        body: 'Ada assigned you',
        workspaceId: 'ws',
        teamId: '1',
        taskId: '9',
        callId: '',
        messageId: '',
        read: false,
        createdAt: DateTime.utc(2026, 1, 1),
      ),
    ]);

    expect(await inbox.watchUnreadCount('u1').first, 1);
    await inbox.markRead(uid: 'u1', notificationId: 'n1');
    expect(await inbox.watchUnreadCount('u1').first, 0);
    expect(inbox.items.single.toPayload()['taskId'], '9');
  });
}
