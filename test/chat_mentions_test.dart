import 'package:dev_hub/features/chat/domain/chat_mentions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('filters team usernames by the active mention query', () {
    expect(ChatMentions.filterUsernames(['Sam', 'ada', 'Ada', 'sally'], 'sa'), [
      'sally',
      'Sam',
    ]);
  });

  test('queryAt reads the mention fragment at the cursor', () {
    final query = ChatMentions.queryAt('hello @ad', 9);
    expect(query, isNotNull);
    expect(query!.query, 'ad');
    expect(ChatMentions.queryAt('hello ada', 9), isNull);
  });

  test('insert replaces the active query with the chosen username', () {
    final inserted = ChatMentions.insert(
      text: 'ping @a',
      cursor: 7,
      username: 'ada',
    );
    expect(inserted.text, 'ping @ada ');
    expect(inserted.cursor, 'ping @ada '.length);
  });

  test('mentioned usernames are parsed from message text', () {
    expect(ChatMentions.mentionedUsernames('Hi @Ada and @sam'), ['Ada', 'sam']);
  });
}
