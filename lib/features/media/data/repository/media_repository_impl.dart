import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/media/data/datasources/media_compressor_data_source.dart';
import 'package:dev_hub/features/media/data/datasources/media_document_data_source.dart';
import 'package:dev_hub/features/media/data/datasources/media_file_opener_data_source.dart';
import 'package:dev_hub/features/media/data/datasources/media_upload_data_source.dart';
import 'package:dev_hub/features/media/data/datasources/voice_recorder_data_source.dart';
import 'package:dev_hub/features/media/data/models/picked_media_model.dart';
import 'package:dev_hub/features/media/domain/entity/media_attachment_entity.dart';
import 'package:dev_hub/features/media/domain/entity/media_kind.dart';
import 'package:dev_hub/features/media/domain/entity/picked_media_entity.dart';
import 'package:dev_hub/features/media/domain/repository/media_repository.dart';
import 'package:dev_hub/features/media/params/media_params.dart';
import 'package:dev_hub/shared/data/datasources/media_data_source.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:fpdart/fpdart.dart';
import 'package:image_picker/image_picker.dart';

class MediaRepositoryImpl implements MediaRepository {
  static const int maxUploadBytes = 25 * 1024 * 1024;

  final MediaDataSource imagePickerDataSource;
  final MediaCompressorDataSource compressorDataSource;
  final MediaDocumentDataSource documentDataSource;
  final MediaFileOpenerDataSource fileOpenerDataSource;
  final VoiceRecorderDataSource voiceRecorderDataSource;
  final MediaUploadDataSource uploadDataSource;

  MediaRepositoryImpl({
    required this.imagePickerDataSource,
    required this.compressorDataSource,
    required this.documentDataSource,
    required this.fileOpenerDataSource,
    required this.voiceRecorderDataSource,
    required this.uploadDataSource,
  });

  @override
  Future<Either<Failure, PickedMediaEntity?>> pickImage(
    MediaPickSource source,
  ) async {
    try {
      final image = await imagePickerDataSource.pickAnImage(
        imageSource: source == MediaPickSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
      );
      if (image == null) return right(null);

      final picked = PickedMediaModel.fromLocalFile(
        kind: MediaKind.image,
        path: image.path,
        fileName: image.name,
        sizeBytes: await image.length(),
        mimeType: image.mimeType,
      );
      return _withinSizeLimit(await compressorDataSource.compressImage(picked));
    } on PlatformException catch (e) {
      debugPrint('Unmapped media permission error (hidden from user): $e');
      return left(PermissionFailure());
    } catch (e) {
      debugPrint('Unmapped media error (hidden from user): $e');
      return left(Failure('Could not pick that image. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, PickedMediaEntity?>> pickDocument() async {
    try {
      final picked = await documentDataSource.pickDocument();
      if (picked == null) return right(null);
      // Images picked as documents are compressed like gallery images.
      return _withinSizeLimit(
        picked.kind == MediaKind.image
            ? await compressorDataSource.compressImage(picked)
            : picked,
      );
    } on PlatformException catch (e) {
      debugPrint('Unmapped media permission error (hidden from user): $e');
      return left(PermissionFailure());
    } catch (e) {
      debugPrint('Unmapped media error (hidden from user): $e');
      return left(Failure('Could not pick that file. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, Unit>> startVoiceRecording() async {
    try {
      await voiceRecorderDataSource.start();
      return right(unit);
    } on Failure catch (failure) {
      return left(failure);
    } catch (e) {
      debugPrint('Unmapped media error (hidden from user): $e');
      return left(Failure('Could not start recording. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, PickedMediaEntity?>> stopVoiceRecording() async {
    try {
      return right(await voiceRecorderDataSource.stop());
    } catch (e) {
      debugPrint('Unmapped media error (hidden from user): $e');
      return left(Failure('Could not finish recording. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, Unit>> cancelVoiceRecording() async {
    try {
      await voiceRecorderDataSource.cancel();
      return right(unit);
    } catch (e) {
      debugPrint('Unmapped media error (hidden from user): $e');
      return left(Failure('Could not cancel recording. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, MediaAttachmentEntity>> uploadMedia(
    UploadMediaParams params,
  ) async {
    try {
      final media = params.media;
      final storagePath =
          'chat/${params.workspaceId}/${params.teamId}/${params.userId}/'
          '${DateTime.now().millisecondsSinceEpoch}_'
          '${_sanitizeFileName(media.fileName)}';
      final uploaded = await uploadDataSource.upload(
        media: media,
        storagePath: storagePath,
      );
      return right(uploaded);
    } catch (e) {
      debugPrint('Unmapped media error (hidden from user): $e');
      return left(Failure('Upload failed. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, Unit>> openDocument(OpenDocumentParams params) async {
    try {
      await fileOpenerDataSource.openFile(
        url: params.url,
        fileName: params.fileName,
        mimeType: params.mimeType,
      );
      return right(unit);
    } on Failure catch (failure) {
      return left(failure);
    } catch (e) {
      debugPrint('Unmapped media error (hidden from user): $e');
      return left(Failure('Could not open file. Please try again.'));
    }
  }
  Either<Failure, PickedMediaEntity?> _withinSizeLimit(
    PickedMediaEntity picked,
  ) {
    if (picked.sizeBytes > maxUploadBytes) {
      return left(Failure('File is too large (max 25 MB)'));
    }
    return right(picked);
  }

  String _sanitizeFileName(String name) {
    return name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  }
}