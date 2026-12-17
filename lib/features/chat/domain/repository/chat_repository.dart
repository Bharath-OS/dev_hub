import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/params/chat_params.dart';
import 'package:fpdart/fpdart.dart';

abstract class ChatRepository {
  Future<Either<Failure, Stream<List<MessageEntity>>>> watchMessages(
    WatchMessagesParams params,
  );

  Future<Either<Failure, MessageEntity>> sendTextMessage(
    SendTextMessageParams params,
  );

  Future<Either<Failure, MessageEntity>> sendMediaMessage(
    SendMediaMessageParams params,
  );

  Future<Either<Failure, MessageEntity>> sendTaskCreatedMessage(
    SendTaskCreatedMessageParams params,
  );

  Future<Either<Failure, MessageEntity>> sendTaskStatusChangedMessage(
    SendTaskStatusChangedMessageParams params,
  );
}
