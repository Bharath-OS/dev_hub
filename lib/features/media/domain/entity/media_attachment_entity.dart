import 'package:dev_hub/features/media/domain/entity/media_kind.dart';

/// A media file that has been uploaded and is ready to be attached to a
/// chat message.
class MediaAttachmentEntity {
  final MediaKind kind;
  final String url;
  final String fileName;
  final int sizeBytes;
  final String mimeType;
  final int? durationMs;

  const MediaAttachmentEntity({
    required this.kind,
    required this.url,
    required this.fileName,
    required this.sizeBytes,
    required this.mimeType,
    this.durationMs,
  });
}