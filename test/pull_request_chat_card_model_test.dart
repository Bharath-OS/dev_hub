import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/mappers/pull_request_chat_card_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PullRequestChatCardModel', () {
    MessageEntity message(String prEvent) => MessageEntity(
          id: '1',
          workspaceId: 'ws',
          teamId: '1',
          senderId: 'github',
          senderName: 'GitHub',
          type: 'pullRequest',
          text: 'PR update',
          createdAt: DateTime(2026, 1, 1, 9, 30),
          status: 'sent',
          prEvent: prEvent,
          prNumber: 99,
          prTitle: 'feat: login',
          prUrl: 'https://github.com/acme/app/pull/99',
          taskId: '42',
          taskTitle: 'Build login',
        );

    test('maps prOpened headline', () {
      final model = PullRequestChatCardModel.fromMessage(message('prOpened'));
      expect(model.headline, 'Pull request opened');
      expect(model.taskLabel, 'Task #42 · Build login');
    });

    test('maps prMerged headline', () {
      final model = PullRequestChatCardModel.fromMessage(message('prMerged'));
      expect(model.headline, 'Pull request merged');
    });

    test('maps prClosed headline', () {
      final model = PullRequestChatCardModel.fromMessage(message('prClosed'));
      expect(model.headline, 'Pull request closed');
    });

    test('maps prApproved headline', () {
      final model = PullRequestChatCardModel.fromMessage(message('prApproved'));
      expect(model.headline, 'Pull request approved');
    });
  });
}