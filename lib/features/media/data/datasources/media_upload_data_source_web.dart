import 'package:dev_hub/core/platform/local_file_bytes.dart';
import 'package:dev_hub/features/media/data/models/media_attachment_model.dart';
import 'package:dev_hub/features/media/domain/entity/picked_media_entity.dart';
import 'package:dev_hub/features/media/data/datasources/media_upload_data_source.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MediaUploadDataSourceImpl implements MediaUploadDataSource {
  static const String bucketName = 'chat_media';

  final SupabaseStorageClient _storageClient;

  MediaUploadDataSourceImpl(this._storageClient);

  @override
  Future<MediaAttachmentModel> upload({
    required PickedMediaEntity media,
    required String storagePath,
  }) async {
    final bytes = await readBytesAtPath(media.path);
    final bucket = _storageClient.from(bucketName);
    await bucket.uploadBinary(
      storagePath,
      bytes,
      fileOptions: FileOptions(
        cacheControl: '3600',
        contentType: media.mimeType,
      ),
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
