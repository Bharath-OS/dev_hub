import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/presentation/mappers/message_ui_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps pullRequest fields into ChatMessage UI model', () {
    final entity = MessageEntity(
      id: 'x',
      workspaceId: 'ws',
      teamId: '1',
      senderId: 'github',
      senderName: 'GitHub',
      type: 'pullRequest',
      text: 'PR opened',
      createdAt: DateTime(2026, 6, 1, 14, 0),
      status: 'sent',
      prEvent: 'prOpened',
      prNumber: 7,
      prTitle: 'Nice PR',
      prUrl: 'https://github.com/o/r/pull/7',
      taskId: '42',
      taskTitle: 'Fix it',
    );

    final ui = entity.toChatMessage(currentUserId: 'me');
    expect(ui.type, ChatMessageType.pullRequest);
    expect(ui.prTitle, 'Nice PR');
    expect(ui.prUrl, 'https://github.com/o/r/pull/7');
    expect(ui.prEvent, 'prOpened');
    expect(ui.prTask, contains('42'));
  });
}