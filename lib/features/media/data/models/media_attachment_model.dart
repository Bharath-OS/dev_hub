import 'package:dev_hub/features/media/domain/entity/media_attachment_entity.dart';

class MediaAttachmentModel extends MediaAttachmentEntity {
  const MediaAttachmentModel({
    required super.kind,
    required super.url,
    required super.fileName,
    required super.sizeBytes,
    required super.mimeType,
    super.durationMs,
  });
}