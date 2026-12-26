import 'package:dev_hub/features/media/domain/entity/picked_media_entity.dart';

abstract interface class MediaCompressorDataSource {
  /// Returns a smaller JPEG copy of [image], or [image] itself when it can't
  /// be compressed or the result would not be smaller.
  Future<PickedMediaEntity> compressImage(PickedMediaEntity image);
}
