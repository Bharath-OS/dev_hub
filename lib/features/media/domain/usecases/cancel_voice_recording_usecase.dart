import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/media/domain/repository/media_repository.dart';
import 'package:fpdart/fpdart.dart';

class CancelVoiceRecordingUseCase implements UseCase<Unit, NoParams> {
  final MediaRepository repository;

  CancelVoiceRecordingUseCase(this.repository);

  @override
  Future<Either<Failure, Unit>> call(NoParams params) {
    return repository.cancelVoiceRecording();
  }
}
