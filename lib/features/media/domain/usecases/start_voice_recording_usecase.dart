import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/media/domain/repository/media_repository.dart';
import 'package:fpdart/fpdart.dart';

class StartVoiceRecordingUseCase implements UseCase<Unit, NoParams> {
  final MediaRepository repository;

  StartVoiceRecordingUseCase(this.repository);

  @override
  Future<Either<Failure, Unit>> call(NoParams params) {
    return repository.startVoiceRecording();
  }
}
