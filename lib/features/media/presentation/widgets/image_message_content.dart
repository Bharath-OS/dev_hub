import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/media/screens/image_viewer_screen.dart';
import 'package:flutter/material.dart';

class ImageMessageContent extends StatelessWidget {
  static const double _size = 220;

  final ChatMessage message;

  const ImageMessageContent({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final url = message.mediaUrl;
    const broken = Center(
      child: Icon(Icons.broken_image_outlined, color: AppColors.outline),
    );

    return GestureDetector(
      onTap: url == null
          ? null
          : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ImageViewerScreen(
                    imageUrl: url,
                    heroTag: message.id,
                    title: message.fileName,
                  ),
                ),
              ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: _size,
          height: _size,
          child: url == null
              ? const ColoredBox(color: AppColors.surfaceContainer, child: broken)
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
    );
  }
}