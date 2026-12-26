import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

ImageProvider<Object> localXFileImageProvider(XFile file) =>
    FileImage(File(file.path));
