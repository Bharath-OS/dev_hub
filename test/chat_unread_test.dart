import 'package:dev_hub/features/chat/domain/chat_unread.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('opens at the first unread message after the saved position', () {
    expect(
      ChatUnread.firstUnreadIndex(
        messageIds: ['a', 'b', 'c', 'd'],
        lastReadMessageId: 'b',
      ),
      2,
    );
  });

  test('opens at the latest message when there is no saved position', () {
    expect(
      ChatUnread.firstUnreadIndex(
        messageIds: ['a', 'b'],
        lastReadMessageId: '',
      ),
      isNull,
    );
  });

  test('pending mentions stay oldest first until visited', () {
    final pending = ChatUnread.pendingMentionIds(
      messages: const [
        ChatMentionCandidate(id: '1', senderId: 'other', text: 'hi @ada'),
        ChatMentionCandidate(id: '2', senderId: 'me', text: 'noted @ada'),
        ChatMentionCandidate(
          id: '3',
          senderId: 'other',
          text: 'again',
          mentionedUsernames: ['ada'],
        ),
      ],
      username: 'ada',
      visitedIds: {'1'},
      currentUserId: 'me',
    );
    expect(pending, ['3']);
  });

  test('landing mention is passed only after a later message is read', () {
    expect(
      ChatUnread.landingMentionPassed(
        messageIds: ['a', 'b', 'c'],
        landingMentionId: 'b',
        lastReadMessageId: 'b',
      ),
      isFalse,
    );
    expect(
      ChatUnread.landingMentionPassed(
        messageIds: ['a', 'b', 'c'],
        landingMentionId: 'b',
        lastReadMessageId: 'c',
      ),
      isTrue,
    );
  });
}
