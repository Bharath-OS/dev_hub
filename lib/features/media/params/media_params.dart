import 'package:dev_hub/features/media/domain/entity/picked_media_entity.dart';

class OpenDocumentParams {
  final String url;
  final String fileName;
  final String? mimeType;

  const OpenDocumentParams({
    required this.url,
    required this.fileName,
    this.mimeType,
  });
}

class UploadMediaParams {
  final PickedMediaEntity media;
  final String workspaceId;
  final String teamId;
  final String userId;

  const UploadMediaParams({
    required this.media,
    required this.workspaceId,
    required this.teamId,
    required this.userId,
  });
}