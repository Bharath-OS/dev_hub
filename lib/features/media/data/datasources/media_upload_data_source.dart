import 'dart:io';

import 'package:dev_hub/features/media/data/models/media_attachment_model.dart';
import 'package:dev_hub/features/media/domain/entity/picked_media_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class MediaUploadDataSource {
  Future<MediaAttachmentModel> upload({
    required PickedMediaEntity media,
    required String storagePath,
  });
}

/// Uploads chat media (images, documents, voice notes) to the dedicated
/// `chat_media` Supabase bucket, under a `chat/<workspaceId>/<teamId>/<userId>/`
/// object path. The bucket must exist and allow these MIME types; it is not
/// created from the app. The shared `avatar_images` data source is not used
/// because it only supports root-level image uploads.
class MediaUploadDataSourceImpl implements MediaUploadDataSource {
  static const String bucketName = 'chat_media';

  final SupabaseStorageClient _storageClient;

  MediaUploadDataSourceImpl(this._storageClient);

  @override
  Future<MediaAttachmentModel> upload({
    required PickedMediaEntity media,
    required String storagePath,
  }) async {
    final bytes = await File(media.path).readAsBytes();
    final bucket = _storageClient.from(bucketName);
    await bucket.uploadBinary(
      storagePath,
      bytes,
      fileOptions: FileOptions(cacheControl: '3600', contentType: media.mimeType),
    );
    return MediaAttachmentModel(
      kind: media.kind,
      url: bucket.getPublicUrl(storagePath),
      fileName: media.fileName,
      sizeBytes: media.sizeBytes,
      mimeType: media.mimeType,
      durationMs: media.durationMs,
    );
  }
}