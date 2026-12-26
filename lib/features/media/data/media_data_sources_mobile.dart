import 'package:dev_hub/features/media/data/datasources/media_compressor_data_source_impl.dart';
import 'package:dev_hub/features/media/data/datasources/media_document_data_source.dart';
import 'package:dev_hub/features/media/data/datasources/media_file_opener_data_source_impl.dart';
import 'package:dev_hub/features/media/data/datasources/media_upload_data_source_impl.dart';
import 'package:dev_hub/features/media/data/datasources/voice_recorder_data_source_impl.dart';
import 'package:dev_hub/features/media/data/media_data_source_bundle.dart';
import 'package:dev_hub/shared/data/datasources/media_data_source.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

MediaDataSourceBundle createMediaDataSourceBundle({
  required SupabaseStorageClient storage,
}) {
  return MediaDataSourceBundle(
    imagePickerDataSource: MediaDataSourceImpl(ImagePicker()),
    compressorDataSource: MediaCompressorDataSourceImpl(),
    documentDataSource: MediaDocumentDataSourceImpl(),
    fileOpenerDataSource: MediaFileOpenerDataSourceImpl(),
    voiceRecorderDataSource: VoiceRecorderDataSourceImpl(AudioRecorder()),
    uploadDataSource: MediaUploadDataSourceImpl(storage),
  );
}
