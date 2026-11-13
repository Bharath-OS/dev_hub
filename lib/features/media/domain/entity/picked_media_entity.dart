import 'package:dev_hub/features/media/domain/entity/media_kind.dart';

/// A local file chosen or recorded by the user that is not uploaded yet.
class PickedMediaEntity {
  final MediaKind kind;
  final String path;
  final String fileName;
  final int sizeBytes;
  final String mimeType;
  final int? durationMs;

  const PickedMediaEntity({
    required this.kind,
    required this.path,
    required this.fileName,
    required this.sizeBytes,
    required this.mimeType,
    this.durationMs,
  });
}