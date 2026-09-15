import 'package:image_picker/image_picker.dart';

abstract interface class MediaDataSource {
  Future<XFile?> pickAnImage({required ImageSource imageSource});
}

class MediaDataSourceImpl implements MediaDataSource {
  final ImagePicker _imagePicker;
  MediaDataSourceImpl(this._imagePicker);

  @override
  Future<XFile?> pickAnImage({
    required ImageSource imageSource,
  }) async {
    final XFile? imageFile = await _imagePicker.pickImage(
      source: imageSource,
      requestFullMetadata: false,
    );
    if (imageFile != null) {
      return imageFile;
    } else {
      return null;
    }
  }
}
