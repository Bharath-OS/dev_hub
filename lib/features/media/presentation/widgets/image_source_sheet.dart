import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/media/domain/entity/media_kind.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the user choose between the gallery and the camera.
class ImageSourceSheet extends StatelessWidget {
  const ImageSourceSheet({super.key});

  static Future<MediaPickSource?> show(BuildContext context) {
    return showModalBottomSheet<MediaPickSource>(
      context: context,
      backgroundColor: AppColors.cardOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ImageSourceSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: Key('chat_photo_library'),
            leading: Icon(
              Icons.photo_library_outlined,
              color: AppColors.accentOf(context),
            ),
            title: Text(
              'Photo library',
              style: AppTextStyles.body.copyWith(color: AppColors.headingOf(context)),
            ),
            onTap: () => Navigator.pop(context, MediaPickSource.gallery),
          ),
          ListTile(
            key: Key('chat_take_photo'),
            leading: Icon(
              Icons.photo_camera_outlined,
              color: AppColors.accentOf(context),
            ),
            title: Text(
              'Take a photo',
              style: AppTextStyles.body.copyWith(color: AppColors.headingOf(context)),
            ),
            onTap: () => Navigator.pop(context, MediaPickSource.camera),
          ),
        ],
      ),
    );
  }
}