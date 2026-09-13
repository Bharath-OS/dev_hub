import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

abstract interface class MediaStorageDataSource {
  Future<String> saveImage(XFile image);

  Future<String> getImage();

  Future<void> removeImage(String imagePath);

  Future<Uint8List> downloadImage(String imagePath);
}
