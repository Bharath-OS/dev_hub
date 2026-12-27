import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/presentation/utils/chat_bubble_layout.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:material_ui/material_ui.dart';

class ImageMessageContent extends StatelessWidget {
  static const double _size = 220;

  final ChatMessage message;

  const ImageMessageContent({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final url = message.mediaUrl;
    final size = math.min(_size, ChatBubbleLayout.maxContentWidth(context));
    const broken = Center(
      child: Icon(Icons.broken_image_outlined, color: AppColors.outline),
    );

    return Semantics(
      button: url != null,
      label: 'View image',
      child: Tooltip(
        message: 'View image',
        child: GestureDetector(
          key: const Key('chat_view_image'),
          onTap: url == null ? null : () => context.openImageViewer(url),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: size,
              height: size,
              child: url == null
                  ? const ColoredBox(
                      color: AppColors.surfaceContainer,
                      child: broken,
                    )
                  : Hero(
                      tag: message.id,
                      child: CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => const ColoredBox(
                          color: AppColors.surfaceContainer,
                          child: Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
                        errorWidget: (_, _, _) => const ColoredBox(
                          color: AppColors.surfaceContainer,
                          child: broken,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
