import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

class LocalXFileImage extends StatelessWidget {
  final XFile file;
  final double? width;
  final double? height;
  final BoxFit fit;

  const LocalXFileImage({
    super.key,
    required this.file,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    return Image.network(
      file.path,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
    );
  }
}
