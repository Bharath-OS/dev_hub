import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/chat/data/datasource/chat_firestore_datasource.dart';
import 'package:dev_hub/features/chat/data/models/message_model.dart';
import 'package:dev_hub/features/chat/domain/chat_mentions.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/repository/chat_repository.dart';
import 'package:dev_hub/features/chat/params/chat_params.dart';
import 'package:fpdart/fpdart.dart';

class ChatRepositoryImpl implements ChatRepository {
  final ChatFirestoreDatasource remoteDatasource;

  ChatRepositoryImpl({required this.remoteDatasource});

  @override
  Future<Either<Failure, Stream<List<MessageEntity>>>> watchMessages(
    WatchMessagesParams params,
  ) async {
    try {
      final stream = remoteDatasource
          .watchMessages(
            workspaceId: params.workspaceId,
            teamId: params.teamId,
            announcement: params.announcement,
          )
          .map((models) => models.map((m) => m.toEntity()).toList());
      return right(stream);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, MessageEntity>> sendTextMessage(
    SendTextMessageParams params,
  ) async {
    try {
      final trimmed = params.text.trim();
      if (trimmed.isEmpty) {
        return left(Failure('Message cannot be empty'));
      }

      final provided = params.messageId?.trim();
      final id = (provided != null && provided.isNotEmpty)
          ? provided
          : remoteDatasource.generateId(
              workspaceId: params.workspaceId,
              teamId: params.teamId,
              announcement: params.announcement,
            );
      final now = DateTime.now();
      final model = MessageModel(
        id: id,
        workspaceId: params.workspaceId,
        teamId: params.teamId,
        senderId: params.senderId,
        senderName: params.senderName,
        senderAvatarUrl: params.senderAvatarUrl,
        type: 'text',
        text: trimmed,
        createdAt: now,
        status: 'sent',
        mentionedUsernames: ChatMentions.mentionedUsernames(trimmed),
      );
      final saved = await remoteDatasource.sendTextMessage(
        model,
        isRetry: params.isRetry,
        announcement: params.announcement,
      );
      return right(saved.toEntity());
    } on Failure catch (error) {
      return left(error);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, MessageEntity>> sendMediaMessage(
    SendMediaMessageParams params,
  ) async {
    try {
      if (params.mediaUrl.isEmpty) {
        return left(Failure('Attachment is missing'));
      }

      final provided = params.messageId?.trim();
      final id = (provided != null && provided.isNotEmpty)
          ? provided
          : remoteDatasource.generateId(
              workspaceId: params.workspaceId,
              teamId: params.teamId,
              announcement: params.announcement,
            );
      final model = MessageModel(
        id: id,
        workspaceId: params.workspaceId,
        teamId: params.teamId,
        senderId: params.senderId,
        senderName: params.senderName,
        senderAvatarUrl: params.senderAvatarUrl,
        type: params.type,
        // Readable fallback for clients that only understand text messages.
        text: switch (params.type) {
          'image' => 'Photo',
          'audio' => 'Voice message',
          _ => params.fileName,
        },
        createdAt: DateTime.now(),
        status: 'sent',
        mediaUrl: params.mediaUrl,
        fileName: params.fileName,
        fileSizeBytes: params.fileSizeBytes,
        mimeType: params.mimeType,
        durationMs: params.durationMs,
      );
      final saved = await remoteDatasource.sendTextMessage(
        model,
        isRetry: params.isRetry,
        announcement: params.announcement,
      );
      return right(saved.toEntity());
    } on Failure catch (error) {
      return left(error);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, MessageEntity>> sendTaskCreatedMessage(
    SendTaskCreatedMessageParams params,
  ) async {
    try {
      final id = remoteDatasource.generateId(
        workspaceId: params.workspaceId,
        teamId: params.teamId,
      );
      final assignees = params.assigneeLogins
          .where((e) => e.trim().isNotEmpty)
          .toList();
      final assigneeLabel = assignees.isEmpty
          ? 'unassigned'
          : assignees.map((a) => '@$a').join(', ');
      final model = MessageModel(
        id: id,
        workspaceId: params.workspaceId,
        teamId: params.teamId,
        senderId: params.senderId,
        senderName: params.senderName,
        senderAvatarUrl: params.senderAvatarUrl,
        type: 'taskCreated',
        text:
            '${params.senderName} created ${params.taskTitle} and assigned to $assigneeLabel',
        createdAt: DateTime.now(),
        status: 'sent',
        taskId: params.taskId,
        taskTitle: params.taskTitle,
        assigneeLogins: assignees,
      );
      final saved = await remoteDatasource.sendTextMessage(model);
      return right(saved.toEntity());
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, MessageEntity>> sendTaskStatusChangedMessage(
    SendTaskStatusChangedMessageParams params,
  ) async {
    try {
      final id = remoteDatasource.generateId(
        workspaceId: params.workspaceId,
        teamId: params.teamId,
      );
      final model = MessageModel(
        id: id,
        workspaceId: params.workspaceId,
        teamId: params.teamId,
        senderId: params.senderId,
        senderName: params.senderName,
        senderAvatarUrl: params.senderAvatarUrl,
        type: 'taskStatusChanged',
        text: params.text,
        createdAt: DateTime.now(),
        status: 'sent',
        taskId: params.taskId,
        taskTitle: params.taskTitle,
        taskStatus: params.taskStatus,
        prNumber: params.prNumber,
        prUrl: params.prUrl,
      );
      final saved = await remoteDatasource.sendTextMessage(model);
      return right(saved.toEntity());
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }
}
