import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/media/domain/entity/media_kind.dart';
import 'package:dev_hub/features/media/domain/entity/picked_media_entity.dart';
import 'package:dev_hub/features/media/domain/repository/media_repository.dart';
import 'package:fpdart/fpdart.dart';

class PickImageUseCase implements UseCase<PickedMediaEntity?, MediaPickSource> {
  final MediaRepository repository;

  PickImageUseCase(this.repository);

  @override
  Future<Either<Failure, PickedMediaEntity?>> call(MediaPickSource params) {
    return repository.pickImage(params);
  }
}
