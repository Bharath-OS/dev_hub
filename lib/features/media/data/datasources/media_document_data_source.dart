import 'package:dev_hub/features/media/data/models/picked_media_model.dart';
import 'package:dev_hub/features/media/data/utils/mime_type_resolver.dart';
import 'package:file_picker/file_picker.dart';

abstract interface class MediaDocumentDataSource {
  Future<PickedMediaModel?> pickDocument();
}

class MediaDocumentDataSourceImpl implements MediaDocumentDataSource {
  @override
  Future<PickedMediaModel?> pickDocument() async {
    final PlatformFile? file = await FilePicker.pickFile();
    if (file == null) return null;
    final path = file.path;
    if (path == null) return null;
    final size = file.lengthSync() ?? await file.length() ?? 0;
    final mimeType = resolveMimeType(file.name);
    return PickedMediaModel.fromLocalFile(
      kind: resolveMediaKind(mimeType),
      path: path,
      fileName: file.name,
      sizeBytes: size,
      mimeType: mimeType,
    );
  }
}