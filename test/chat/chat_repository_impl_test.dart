import 'package:dev_hub/features/chat/data/datasource/chat_firestore_datasource.dart';
import 'package:dev_hub/features/chat/data/models/message_model.dart';
import 'package:dev_hub/features/chat/data/repository/chat_repository_impl.dart';
import 'package:dev_hub/features/chat/params/chat_params.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDatasource implements ChatFirestoreDatasource {
  bool? lastIsRetry;

  @override
  Future<MessageModel> sendTextMessage(
    MessageModel model, {
    bool isRetry = false,
    bool announcement = false,
  }) async {
    lastIsRetry = isRetry;
    lastAnnouncement = announcement;
    return model;
  }

  bool? lastAnnouncement;

  @override
  Stream<List<MessageModel>> watchMessages({
    required String workspaceId,
    required String teamId,
    bool announcement = false,
  }) {
    lastAnnouncement = announcement;
    return const Stream.empty();
  }

  @override
  String generateId({
    required String workspaceId,
    required String teamId,
    bool announcement = false,
  }) =>
      'generated-id';
}

void main() {
  late ChatRepositoryImpl repository;

  setUp(() {
    repository = ChatRepositoryImpl(remoteDatasource: _FakeDatasource());
  });

  test('rejects whitespace-only text', () async {
    final result = await repository.sendTextMessage(
      const SendTextMessageParams(
        workspaceId: 'w1',
        teamId: 't1',
        senderId: 'u1',
        senderName: 'Alex',
        text: '   \n\t  ',
      ),
    );

    expect(result.isLeft(), isTrue);
    result.fold(
      (failure) => expect(failure.message, 'Message cannot be empty'),
      (_) => fail('expected left'),
    );
  });

  test('trims text before persisting', () async {
    final result = await repository.sendTextMessage(
      const SendTextMessageParams(
        workspaceId: 'w1',
        teamId: 't1',
        senderId: 'u1',
        senderName: 'Alex',
        text: '  hello team  ',
      ),
    );

    expect(result.isRight(), isTrue);
    result.fold(
      (_) => fail('expected right'),
      (entity) => expect(entity.text, 'hello team'),
    );
  });

  test('announcement watch and send target the announcement collection', () async {
    final ds = _FakeDatasource();
    final repo = ChatRepositoryImpl(remoteDatasource: ds);

    await repo.watchMessages(
      const WatchMessagesParams(
        workspaceId: 'w1',
        teamId: 'announcement',
        announcement: true,
      ),
    );
    expect(ds.lastAnnouncement, isTrue);

    await repo.sendTextMessage(
      const SendTextMessageParams(
        workspaceId: 'w1',
        teamId: 'announcement',
        senderId: 'u1',
        senderName: 'Alex',
        text: 'Ship it',
        announcement: true,
      ),
    );
    expect(ds.lastAnnouncement, isTrue);
  });

  test('passes isRetry through to datasource', () async {
    final ds = _FakeDatasource();
    final repo = ChatRepositoryImpl(remoteDatasource: ds);

    await repo.sendTextMessage(
      const SendTextMessageParams(
        workspaceId: 'w1',
        teamId: 't1',
        senderId: 'u1',
        senderName: 'Alex',
        text: 'retry me',
        messageId: 'm-retry',
        isRetry: true,
      ),
    );

    expect(ds.lastIsRetry, isTrue);

    await repo.sendTextMessage(
      const SendTextMessageParams(
        workspaceId: 'w1',
        teamId: 't1',
        senderId: 'u1',
        senderName: 'Alex',
        text: 'first send',
        messageId: 'm-first',
      ),
    );

    expect(ds.lastIsRetry, isFalse);
  });

  test('rejects media without url', () async {
    final result = await repository.sendMediaMessage(
      const SendMediaMessageParams(
        workspaceId: 'w1',
        teamId: 't1',
        senderId: 'u1',
        senderName: 'Alex',
        type: 'image',
        mediaUrl: '',
        fileName: 'photo.jpg',
        fileSizeBytes: 10,
        mimeType: 'image/jpeg',
      ),
    );

    expect(result.isLeft(), isTrue);
    result.fold(
      (failure) => expect(failure.message, 'Attachment is missing'),
      (_) => fail('expected left'),
    );
  });
}