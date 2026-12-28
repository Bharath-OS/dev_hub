import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:material_ui/material_ui.dart';

class ImageViewerScreen extends StatelessWidget {
  final String imageUrl;
  final String heroTag;
  final String? title;

  const ImageViewerScreen({
    super.key,
    required this.imageUrl,
    required this.heroTag,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.onPrimaryFillOf(context),
        title: Text(title ?? '', overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        child: Center(
          child: InteractiveViewer(
            minScale: 1,
            maxScale: 5,
            child: Hero(
              tag: heroTag,
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.contain,
                placeholder: (_, _) =>
                    const Center(child: CircularProgressIndicator()),
                errorWidget: (_, _, _) => Icon(
                  Icons.broken_image_outlined,
                  color: AppColors.onPrimaryFillOf(context),
                  size: 48,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}