import 'package:dev_hub/features/media/data/datasources/media_compressor_data_source.dart';
import 'package:dev_hub/features/media/data/datasources/media_document_data_source.dart';
import 'package:dev_hub/features/media/data/datasources/media_file_opener_data_source.dart';
import 'package:dev_hub/features/media/data/datasources/media_upload_data_source.dart';
import 'package:dev_hub/features/media/data/datasources/voice_recorder_data_source.dart';
import 'package:dev_hub/shared/data/datasources/media_data_source.dart';
class MediaDataSourceBundle {
  final MediaDataSource imagePickerDataSource;
  final MediaCompressorDataSource compressorDataSource;
  final MediaDocumentDataSource documentDataSource;
  final MediaFileOpenerDataSource fileOpenerDataSource;
  final VoiceRecorderDataSource voiceRecorderDataSource;
  final MediaUploadDataSource uploadDataSource;

  const MediaDataSourceBundle({
    required this.imagePickerDataSource,
    required this.compressorDataSource,
    required this.documentDataSource,
    required this.fileOpenerDataSource,
    required this.voiceRecorderDataSource,
    required this.uploadDataSource,
  });
}
