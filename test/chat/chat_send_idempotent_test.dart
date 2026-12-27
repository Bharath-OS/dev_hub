import 'package:dev_hub/features/chat/data/datasource/chat_firestore_datasource.dart';
import 'package:dev_hub/features/chat/data/models/message_model.dart';
import 'package:flutter_test/flutter_test.dart';

MessageModel _message({
  String id = 'm1',
  String senderId = 'u1',
}) {
  return MessageModel(
    id: id,
    workspaceId: 'w1',
    teamId: 't1',
    senderId: senderId,
    senderName: 'Alex',
    type: 'text',
    text: 'hello',
    createdAt: DateTime.utc(2026, 3, 1),
    status: 'sent',
  );
}

void main() {
  group('chatMessageAlreadyPersistedBySender', () {
    test('false when doc missing', () {
      expect(
        chatMessageAlreadyPersistedBySender(
          exists: false,
          data: null,
          senderId: 'u1',
        ),
        isFalse,
      );
    });

    test('true when same sender already on server', () {
      expect(
        chatMessageAlreadyPersistedBySender(
          exists: true,
          data: {'senderId': 'u1', 'text': 'hello'},
          senderId: 'u1',
        ),
        isTrue,
      );
    });

    test('false when different sender', () {
      expect(
        chatMessageAlreadyPersistedBySender(
          exists: true,
          data: {'senderId': 'other'},
          senderId: 'u1',
        ),
        isFalse,
      );
    });
  });

  group('sendChatMessageCreateOrReuse', () {
    test('skips create when server doc exists for same sender', () async {
      var createCalls = 0;
      final result = await sendChatMessageCreateOrReuse(
        message: _message(),
        readServerDoc: () async => (
          exists: true,
          data: {'senderId': 'u1', 'text': 'hello'},
        ),
        create: (_) async {
          createCalls++;
        },
      );

      expect(result.id, 'm1');
      expect(createCalls, 0);
    });

    test('creates when server doc is missing', () async {
      var createCalls = 0;
      MessageModel? created;
      final result = await sendChatMessageCreateOrReuse(
        message: _message(),
        readServerDoc: () async => (exists: false, data: null),
        create: (m) async {
          createCalls++;
          created = m;
        },
      );

      expect(result.id, 'm1');
      expect(createCalls, 1);
      expect(created?.text, 'hello');
    });

    test('creates when server get throws (offline)', () async {
      var createCalls = 0;
      await sendChatMessageCreateOrReuse(
        message: _message(),
        readServerDoc: () async {
          throw Exception('unavailable');
        },
        create: (_) async {
          createCalls++;
        },
      );
      expect(createCalls, 1);
    });
  });
}
