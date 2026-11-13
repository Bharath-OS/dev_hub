import 'package:dev_hub/features/media/data/utils/mime_type_resolver.dart';
import 'package:dev_hub/features/media/domain/entity/media_kind.dart';
import 'package:dev_hub/features/media/domain/entity/picked_media_entity.dart';

class PickedMediaModel extends PickedMediaEntity {
  const PickedMediaModel({
    required super.kind,
    required super.path,
    required super.fileName,
    required super.sizeBytes,
    required super.mimeType,
    super.durationMs,
  });

  factory PickedMediaModel.fromLocalFile({
    required MediaKind kind,
    required String path,
    required String fileName,
    required int sizeBytes,
    String? mimeType,
    int? durationMs,
  }) {
    return PickedMediaModel(
      kind: kind,
      path: path,
      fileName: fileName,
      sizeBytes: sizeBytes,
      mimeType: (mimeType != null && mimeType.isNotEmpty)
          ? mimeType
          : resolveMimeType(fileName),
      durationMs: durationMs,
    );
  }
}