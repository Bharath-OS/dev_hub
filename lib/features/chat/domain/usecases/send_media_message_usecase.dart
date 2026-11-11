import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/repository/chat_repository.dart';
import 'package:dev_hub/features/chat/params/chat_params.dart';
import 'package:fpdart/fpdart.dart';

class SendMediaMessageUseCase
    implements UseCase<MessageEntity, SendMediaMessageParams> {
  final ChatRepository repository;

  SendMediaMessageUseCase(this.repository);

  @override
  Future<Either<Failure, MessageEntity>> call(SendMediaMessageParams params) {
    return repository.sendMediaMessage(params);
  }
}