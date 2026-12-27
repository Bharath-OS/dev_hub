import 'dart:async';

import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/repository/chat_repository.dart';
import 'package:dev_hub/features/chat/params/chat_params.dart';
import 'package:fpdart/fpdart.dart';

class FakeChatRepository implements ChatRepository {
  FakeChatRepository({List<MessageEntity>? seed})
    : _messages = List<MessageEntity>.from(seed ?? []);

  final List<MessageEntity> _messages;
  StreamController<List<MessageEntity>>? _watchController;

  bool failNextTextSend = false;
  bool failNextMediaSend = false;
  bool failWatch = false;
  String watchFailureMessage = 'Connection lost';
  int textSendAttempts = 0;
  int mediaSendAttempts = 0;

  Stream<List<MessageEntity>> _watchStream() {
    _watchController ??= StreamController<List<MessageEntity>>.broadcast(
      onListen: () {
        if (_watchController?.isClosed ?? true) return;
        if (failWatch) {
          _watchController!.addError(watchFailureMessage);
          return;
        }
        _watchController!.add(List<MessageEntity>.unmodifiable(_messages));
      },
    );
    return _watchController!.stream;
  }

  void emitMessages() {
    if (_watchController == null || _watchController!.isClosed) return;
    _watchController!.add(List<MessageEntity>.unmodifiable(_messages));
  }

  void emitStreamError([String? message]) {
    if (_watchController == null || _watchController!.isClosed) return;
    _watchController!.addError(message ?? watchFailureMessage);
  }

  @override
  Future<Either<Failure, Stream<List<MessageEntity>>>> watchMessages(
    WatchMessagesParams params,
  ) async {
    if (failWatch) {
      return left(Failure(watchFailureMessage));
    }
    return right(_watchStream());
  }

  @override
  Future<Either<Failure, MessageEntity>> sendTextMessage(
    SendTextMessageParams params,
  ) async {
    textSendAttempts++;
    final trimmed = params.text.trim();
    if (trimmed.isEmpty) {
      return left(Failure('Message cannot be empty'));
    }
    if (failNextTextSend) {
      failNextTextSend = false;
      return left(Failure('Network error'));
    }

    final id = (params.messageId != null && params.messageId!.isNotEmpty)
        ? params.messageId!
        : 'msg-${_messages.length + 1}';
    final entity = MessageEntity(
      id: id,
      workspaceId: params.workspaceId,
      teamId: params.teamId,
      senderId: params.senderId,
      senderName: params.senderName,
      senderAvatarUrl: params.senderAvatarUrl,
      type: 'text',
      text: trimmed,
      createdAt: DateTime.now().toUtc(),
      status: 'sent',
    );
    _messages.add(entity);
    emitMessages();
    return right(entity);
  }

  @override
  Future<Either<Failure, MessageEntity>> sendMediaMessage(
    SendMediaMessageParams params,
  ) async {
    mediaSendAttempts++;
    if (params.mediaUrl.isEmpty) {
      return left(Failure('Attachment is missing'));
    }
    if (failNextMediaSend) {
      failNextMediaSend = false;
      return left(Failure('Upload failed'));
    }

    final id = (params.messageId != null && params.messageId!.isNotEmpty)
        ? params.messageId!
        : 'media-${_messages.length + 1}';
    final entity = MessageEntity(
      id: id,
      workspaceId: params.workspaceId,
      teamId: params.teamId,
      senderId: params.senderId,
      senderName: params.senderName,
      senderAvatarUrl: params.senderAvatarUrl,
      type: params.type,
      text: params.type == 'image' ? 'Photo' : params.fileName,
      createdAt: DateTime.now().toUtc(),
      status: 'sent',
      mediaUrl: params.mediaUrl,
      fileName: params.fileName,
      fileSizeBytes: params.fileSizeBytes,
      mimeType: params.mimeType,
      durationMs: params.durationMs,
    );
    _messages.add(entity);
    emitMessages();
    return right(entity);
  }

  @override
  Future<Either<Failure, MessageEntity>> sendTaskCreatedMessage(
    SendTaskCreatedMessageParams params,
  ) async {
    return left(Failure('not implemented'));
  }

  @override
  Future<Either<Failure, MessageEntity>> sendTaskStatusChangedMessage(
    SendTaskStatusChangedMessageParams params,
  ) async {
    return left(Failure('not implemented'));
  }

  void dispose() {
    _watchController?.close();
    _watchController = null;
  }
}