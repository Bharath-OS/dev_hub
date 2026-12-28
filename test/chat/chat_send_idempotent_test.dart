import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/errors/failures.dart';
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

/// Mirrors first-send vs retry routing in [ChatFirestoreDatasourceImpl].
Future<MessageModel> _sendForTest({
  required MessageModel message,
  required bool isRetry,
  required Future<({bool exists, Map<String, dynamic>? data})> Function()
      readServerDoc,
  required Future<void> Function(MessageModel message) create,
}) async {
  if (!isRetry) {
    await create(message);
    return message;
  }
  return retryChatMessageCreateOrReuse(
    message: message,
    readServerDoc: readServerDoc,
    create: create,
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

  group('first send (no server read)', () {
    test('queues create without reading server', () async {
      var readCalls = 0;
      var createCalls = 0;

      await _sendForTest(
        message: _message(),
        isRetry: false,
        readServerDoc: () async {
          readCalls++;
          return (exists: false, data: null);
        },
        create: (_) async {
          createCalls++;
        },
      );

      expect(readCalls, 0);
      expect(createCalls, 1);
    });
  });

  group('retryChatMessageCreateOrReuse', () {
    test('skips create when server doc exists for same sender', () async {
      var createCalls = 0;
      final result = await retryChatMessageCreateOrReuse(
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
      final result = await retryChatMessageCreateOrReuse(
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

    test('keeps pending (no write) when server check fails offline', () async {
      var createCalls = 0;
      await expectLater(
        () => retryChatMessageCreateOrReuse(
          message: _message(),
          readServerDoc: () async {
            throw Exception('unavailable');
          },
          create: (_) async {
            createCalls++;
          },
        ),
        throwsA(isA<OfflineSyncFailure>()),
      );
      expect(createCalls, 0);
    });

    test('permission-denied is not reported as offline sync', () async {
      var createCalls = 0;
      await expectLater(
        () => retryChatMessageCreateOrReuse(
          message: _message(),
          readServerDoc: () async {
            throw FirebaseException(
              plugin: 'cloud_firestore',
              code: 'permission-denied',
              message: 'Missing or insufficient permissions.',
            );
          },
          create: (_) async {
            createCalls++;
          },
        ),
        throwsA(isA<PermissionFailure>()),
      );
      expect(createCalls, 0);
    });

    test('retry path reads then creates when missing', () async {
      var readCalls = 0;
      var createCalls = 0;

      await _sendForTest(
        message: _message(),
        isRetry: true,
        readServerDoc: () async {
          readCalls++;
          return (exists: false, data: null);
        },
        create: (_) async {
          createCalls++;
        },
      );

      expect(readCalls, 1);
      expect(createCalls, 1);
    });

    test('retry path reads and skips create when exists', () async {
      var readCalls = 0;
      var createCalls = 0;

      await _sendForTest(
        message: _message(),
        isRetry: true,
        readServerDoc: () async {
          readCalls++;
          return (exists: true, data: {'senderId': 'u1'});
        },
        create: (_) async {
          createCalls++;
        },
      );

      expect(readCalls, 1);
      expect(createCalls, 0);
    });
  });
}
