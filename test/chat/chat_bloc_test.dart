import 'package:dev_hub/features/chat/domain/usecases/send_media_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/send_text_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/watch_messages_usecase.dart';
import 'package:dev_hub/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_chat_repository.dart';

void main() {
  late FakeChatRepository repository;
  late ChatBloc bloc;

  setUp(() {
    repository = FakeChatRepository();
    bloc = ChatBloc(
      watchMessagesUseCase: WatchMessagesUseCase(repository),
      sendTextMessageUseCase: SendTextMessageUseCase(repository),
      sendMediaMessageUseCase: SendMediaMessageUseCase(repository),
    );
  });

  tearDown(() async {
    await bloc.close();
    repository.dispose();
  });

  test('watch stream emits loaded state', () async {
    bloc.add(const ChatWatchStarted(workspaceId: 'w1', teamId: 't1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<ChatLoaded>());
    expect((bloc.state as ChatLoaded).messages, isEmpty);
  });

  test('failed text send exposes retry payload then succeeds on retry', () async {
    bloc.add(const ChatWatchStarted(workspaceId: 'w1', teamId: 't1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    repository.failNextTextSend = true;

    bloc.add(
      const ChatSendTextRequested(
        workspaceId: 'w1',
        teamId: 't1',
        senderId: 'u1',
        senderName: 'Alex',
        text: 'hi',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final failed = bloc.state as ChatLoaded;
    expect(failed.sendError, isNotNull);
    expect(failed.sendError!.toLowerCase(), contains('offline'));
    expect(failed.pendingRetry, isA<ChatFailedTextSend>());
    final retryId =
        (failed.pendingRetry as ChatFailedTextSend).params.messageId;
    expect(retryId, isNotNull);
    expect(retryId, isNotEmpty);

    bloc.add(const ChatRetrySendRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final success = bloc.state as ChatLoaded;
    expect(success.sendError, isNull);
    expect(success.messages, hasLength(1));
    expect(success.messages.first.text, 'hi');
    expect(success.messages.first.id, retryId);
    expect(repository.textSendAttempts, 2);
  });

  test('message stream updates keep send error visible', () async {
    bloc.add(const ChatWatchStarted(workspaceId: 'w1', teamId: 't1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    repository.failNextTextSend = true;
    bloc.add(
      const ChatSendTextRequested(
        workspaceId: 'w1',
        teamId: 't1',
        senderId: 'u1',
        senderName: 'Alex',
        text: 'oops',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final failed = bloc.state as ChatLoaded;
    expect(failed.sendError, isNotNull);

    repository.emitMessages();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final afterStream = bloc.state as ChatLoaded;
    expect(afterStream.sendError, failed.sendError);
    expect(afterStream.pendingRetry, isA<ChatFailedTextSend>());
  });

  test('failed media send retries into message list', () async {
    bloc.add(const ChatWatchStarted(workspaceId: 'w1', teamId: 't1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    repository.failNextMediaSend = true;

    bloc.add(
      const ChatSendMediaRequested(
        workspaceId: 'w1',
        teamId: 't1',
        senderId: 'u1',
        senderName: 'Alex',
        type: 'image',
        mediaUrl: 'https://cdn.test/photo.jpg',
        fileName: 'photo.jpg',
        fileSizeBytes: 42,
        mimeType: 'image/jpeg',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final failedMedia = bloc.state as ChatLoaded;
    expect(failedMedia.sendError, isNotNull);
    final mediaRetryId =
        (failedMedia.pendingRetry as ChatFailedMediaSend).params.messageId;
    expect(mediaRetryId, isNotNull);

    bloc.add(const ChatRetrySendRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final loaded = bloc.state as ChatLoaded;
    expect(loaded.messages, hasLength(1));
    expect(loaded.messages.first.type, 'image');
    expect(loaded.messages.first.id, mediaRetryId);
    expect(repository.mediaSendAttempts, 2);
  });
}