import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/media/domain/entity/media_attachment_entity.dart';
import 'package:dev_hub/features/media/domain/repository/media_repository.dart';
import 'package:dev_hub/features/media/params/media_params.dart';
import 'package:fpdart/fpdart.dart';

class UploadMediaUseCase implements UseCase<MediaAttachmentEntity, UploadMediaParams> {
  final MediaRepository repository;

  UploadMediaUseCase(this.repository);

  @override
  Future<Either<Failure, MediaAttachmentEntity>> call(UploadMediaParams params) {
    return repository.uploadMedia(params);
  }
}
