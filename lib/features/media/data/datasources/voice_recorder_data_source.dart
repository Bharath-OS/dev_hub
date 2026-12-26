import 'package:dev_hub/features/media/data/models/picked_media_model.dart';

abstract interface class VoiceRecorderDataSource {
  Future<void> start();

  Future<PickedMediaModel?> stop();

  Future<void> cancel();
}
