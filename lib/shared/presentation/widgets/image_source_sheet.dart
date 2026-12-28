import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_text_styles.dart';

/// Shared source picker for gallery / camera.
/// Use from profile, workspace, chat, or any other image upload entry point.
Future<ImageSource?> showImageSourceSheet({
  required BuildContext context,
  String title = 'Select image',
}) {
  final options = <({ImageSource source, String label})>[
    (source: ImageSource.gallery, label: 'Choose from gallery'),
    (source: ImageSource.camera, label: 'Take a photo'),
  ];

  return showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: AppColors.cardOf(context),
    shape: RoundedRectangleBorder(borderRadius: AppRadius.lgBorderRadius),
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Text(
              title,
              style: AppTextStyles.title.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.headingOf(context),
              ),
            ),
          ),
          for (final option in options)
            ListTile(
              leading: Icon(
                option.source == ImageSource.camera
                    ? Icons.photo_camera_outlined
                    : Icons.photo_library_outlined,
                color: AppColors.accentOf(context),
              ),
              title: Text(
                option.label,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.headingOf(context),
                ),
              ),
              onTap: () => Navigator.of(sheetContext).pop(option.source),
            ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    ),
  );
}
