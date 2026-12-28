import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/media/domain/entity/media_kind.dart';
import 'package:material_ui/material_ui.dart';

class MediaUploadBanner extends StatelessWidget {
  final MediaKind kind;

  const MediaUploadBanner({super.key, required this.kind});

  @override
  Widget build(BuildContext context) {
    final label = switch (kind) {
      MediaKind.image => 'Uploading photo...',
      MediaKind.audio => 'Uploading voice message...',
      MediaKind.file => 'Uploading document...',
    };

    return Container(
      color: AppColors.onPrimaryOf(context),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mutedOf(context),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          const LinearProgressIndicator(minHeight: 3),
        ],
      ),
    );
  }
}