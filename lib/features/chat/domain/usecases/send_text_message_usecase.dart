import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/repository/chat_repository.dart';
import 'package:dev_hub/features/chat/params/chat_params.dart';
import 'package:fpdart/fpdart.dart';

class SendTextMessageUseCase
    implements UseCase<MessageEntity, SendTextMessageParams> {
  final ChatRepository repository;

  SendTextMessageUseCase(this.repository);

  @override
  Future<Either<Failure, MessageEntity>> call(SendTextMessageParams params) {
    return repository.sendTextMessage(params);
  }
}
