import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/media/data/datasources/voice_recorder_data_source.dart';
import 'package:dev_hub/features/media/data/models/picked_media_model.dart';

class VoiceRecorderDataSourceImpl implements VoiceRecorderDataSource {
  @override
  Future<void> cancel() async {}

  @override
  Future<void> start() async {
    throw Failure('Voice messages are not supported on web yet');
  }

  @override
  Future<PickedMediaModel?> stop() async => null;
}
