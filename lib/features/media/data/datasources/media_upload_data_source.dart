import 'package:dev_hub/features/media/data/models/media_attachment_model.dart';
import 'package:dev_hub/features/media/domain/entity/picked_media_entity.dart';

abstract interface class MediaUploadDataSource {
  Future<MediaAttachmentModel> upload({
    required PickedMediaEntity media,
    required String storagePath,
  });
}
