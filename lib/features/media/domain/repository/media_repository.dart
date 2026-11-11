import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/media/domain/entity/media_attachment_entity.dart';
import 'package:dev_hub/features/media/domain/entity/media_kind.dart';
import 'package:dev_hub/features/media/domain/entity/picked_media_entity.dart';
import 'package:dev_hub/features/media/params/media_params.dart';
import 'package:fpdart/fpdart.dart';

abstract interface class MediaRepository {
  /// Returns `null` when the user dismisses the picker.
  Future<Either<Failure, PickedMediaEntity?>> pickImage(MediaPickSource source);

  /// Returns `null` when the user dismisses the picker.
  Future<Either<Failure, PickedMediaEntity?>> pickDocument();

  Future<Either<Failure, Unit>> startVoiceRecording();

  /// Returns `null` when nothing usable was recorded.
  Future<Either<Failure, PickedMediaEntity?>> stopVoiceRecording();

  Future<Either<Failure, Unit>> cancelVoiceRecording();

  Future<Either<Failure, MediaAttachmentEntity>> uploadMedia(
    UploadMediaParams params,
  );

  /// Downloads a received document and opens it with an external app.
  Future<Either<Failure, Unit>> openDocument(OpenDocumentParams params);
}