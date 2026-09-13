import 'package:image_picker/image_picker.dart';

abstract interface class MediaDataSource {
  Future<XFile?> pickAnImageFromGallery();

  Future<XFile?> pickAnImageWithCamera();
}

class MediaDataSourceImpl implements MediaDataSource {
  final ImagePicker _imagePicker;
  MediaDataSourceImpl(this._imagePicker);

  @override
  Future<XFile?> pickAnImageFromGallery() async {
    final imageFile = await _imagePicker.pickImage(source: ImageSource.gallery,requestFullMetadata: false,);
    if (imageFile != null) {
      return imageFile;
    } else {
      return null;
    }
  }

  @override
  Future<XFile?> pickAnImageWithCamera() async {
    final imageFile = await _imagePicker.pickImage(source: ImageSource.camera);

    if(imageFile != null){
      return imageFile;
    }else{
      return null;
    }
  }
}
