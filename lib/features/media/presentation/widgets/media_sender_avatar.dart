import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

class MediaSenderAvatar extends StatelessWidget {
  final String name;
  final String? avatarUrl;

  const MediaSenderAvatar({super.key, required this.name, this.avatarUrl});

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final bg = AppColors.softSurfaceOf(context);
    final fg = AppColors.contrastingOn(bg, underlay: AppColors.cardOf(context));
    final fallback = Center(
      child: Text(
        initial,
        style: AppTextStyles.bodyMedium.copyWith(
          color: fg,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 36,
        height: 36,
        color: bg,
        child: avatarUrl != null && avatarUrl!.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: avatarUrl!,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => fallback,
                placeholder: (_, _) => fallback,
              )
            : fallback,
      ),
    );
  }
}
