import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/features/media/domain/entity/media_kind.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the user choose between the gallery and the camera.
class ImageSourceSheet extends StatelessWidget {
  const ImageSourceSheet({super.key});

  static Future<MediaPickSource?> show(BuildContext context) {
    return showModalBottomSheet<MediaPickSource>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const ImageSourceSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Photo library'),
            onTap: () => Navigator.pop(context, MediaPickSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Take a photo'),
            onTap: () => Navigator.pop(context, MediaPickSource.camera),
          ),
        ],
      ),
    );
  }
}