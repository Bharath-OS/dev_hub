import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

ImageProvider<Object> localXFileImageProvider(XFile file) =>
    NetworkImage(file.path);
