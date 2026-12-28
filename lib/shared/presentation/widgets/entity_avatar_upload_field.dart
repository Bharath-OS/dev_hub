import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/platform/local_x_file_image_provider.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/shared/presentation/bloc/picture_bloc/image_picker_bloc.dart';
import 'package:dev_hub/shared/presentation/widgets/image_preview_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/image_source_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Label + circular preview + upload control for entity icons (workspace, team).
///
/// Expects an ancestor [ImagePickerBloc]. Parent forms read
/// [ImagePickedState.pickedImage] on submit.
class EntityAvatarUploadField extends StatefulWidget {
  final String label;
  final String sourceSheetTitle;
  final String? existingAvatarUrl;
  final String initialsFallback;
  final String Function() initialsBuilder;

  const EntityAvatarUploadField({
    super.key,
    required this.label,
    required this.sourceSheetTitle,
    required this.initialsBuilder,
    this.existingAvatarUrl,
    this.initialsFallback = 'D',
  });

  @override
  State<EntityAvatarUploadField> createState() =>
      _EntityAvatarUploadFieldState();
}

class _EntityAvatarUploadFieldState extends State<EntityAvatarUploadField> {
  bool _previewShown = false;

  Future<void> _onUploadTapped() async {
    final source = await showImageSourceSheet(
      context: context,
      title: widget.sourceSheetTitle,
    );
    if (!mounted || source == null) return;
    context.read<ImagePickerBloc>().add(PickImageEvent(imageSource: source));
  }

  Widget _buildAvatarPreview(ImagePickerState state) {
    final hasPickedImage = state is ImagePickedState;
    final existingAvatarUrl = widget.existingAvatarUrl;
    final hasExistingAvatar =
        existingAvatarUrl != null && existingAvatarUrl.isNotEmpty;

    DecorationImage? decorationImage;
    if (hasPickedImage) {
      decorationImage = DecorationImage(
        image: localXFileImageProvider(state.pickedImage),
        fit: BoxFit.cover,
      );
    } else if (hasExistingAvatar) {
      decorationImage = DecorationImage(
        image: CachedNetworkImageProvider(existingAvatarUrl),
        fit: BoxFit.cover,
      );
    }

    final showInitial =
        !hasPickedImage &&
        !hasExistingAvatar &&
        (state is ImagePickerInitial ||
            state is ImagePickingFailure ||
            state is ImageNotPickedState);

    final initials = widget.initialsBuilder();
    final displayInitial = initials.isEmpty
        ? widget.initialsFallback
        : initials[0].toUpperCase();

    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        image: decorationImage,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.accentOf(context), width: 2),
      ),
      padding: const EdgeInsets.all(2),
      child: showInitial
          ? Container(
              decoration: BoxDecoration(
                color: AppColors.accentOf(context),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                displayInitial,
                style: AppTextStyles.title.copyWith(
                  color: AppColors.onPrimaryOf(context),
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.headingOf(context),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        BlocConsumer<ImagePickerBloc, ImagePickerState>(
          listener: (context, state) {
            if (state is ImagePickingFailure) {
              showAppSnackBar(message: state.message, context: context);
            } else if (state is ImagePickerInitial) {
              _previewShown = false;
            } else if (state is ImagePickedState && !_previewShown) {
              _previewShown = true;
              final pickerBloc = context.read<ImagePickerBloc>();
              ImagePreviewSheet.show(context, state.pickedImage).then((
                confirmed,
              ) {
                if (confirmed != true && mounted) {
                  pickerBloc.add(ResetImagePickerEvent());
                }
              });
            }
          },
          builder: (context, state) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildAvatarPreview(state),
                SizedBox(width: AppSpacing.md),
                Column(
                  children: [
                    GestureDetector(
                      onTap: _onUploadTapped,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.pageOf(context),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.borderOf(context),
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: Icon(
                          Icons.upload,
                          color: AppColors.mutedOf(context),
                          size: 20,
                        ),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Upload',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.mutedOf(context),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
