import 'package:dev_hub/features/media/data/datasources/media_compressor_data_source.dart';
import 'package:dev_hub/features/media/domain/entity/picked_media_entity.dart';

/// Web skips native compression and uploads the picked image bytes as-is.
class MediaCompressorDataSourceImpl implements MediaCompressorDataSource {
  @override
  Future<PickedMediaEntity> compressImage(PickedMediaEntity image) async =>
      image;
}
