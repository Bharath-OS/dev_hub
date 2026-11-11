import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/media/domain/entity/picked_media_entity.dart';
import 'package:dev_hub/features/media/domain/repository/media_repository.dart';
import 'package:fpdart/fpdart.dart';

class StopVoiceRecordingUseCase implements UseCase<PickedMediaEntity?, NoParams> {
  final MediaRepository repository;

  StopVoiceRecordingUseCase(this.repository);

  @override
  Future<Either<Failure, PickedMediaEntity?>> call(NoParams params) {
    return repository.stopVoiceRecording();
  }
}
