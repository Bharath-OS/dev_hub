import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/shared/presentation/bloc/picture_bloc/image_picker_bloc.dart';
import 'package:dev_hub/shared/presentation/widgets/image_preview_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/constants/app_text_styles.dart';
import '../../bloc/profile_bloc.dart';

class ProfileHeaderSection extends StatefulWidget {
  const ProfileHeaderSection({super.key});

  @override
  State<ProfileHeaderSection> createState() => _ProfileHeaderSectionState();
}

class _ProfileHeaderSectionState extends State<ProfileHeaderSection> {
  /// Guards against showing the preview sheet more than once for the same pick.
  bool _previewShown = false;

  /// Last avatar url applied through this screen, so the header keeps showing
  /// the uploaded picture even before the auth state is refreshed.
  String? _pendingAvatarUrl;

  /// Prefers the freshly uploaded picture over the signed-in user's avatar.
  String? _resolveAvatarUrl(AuthState authState) {
    if (_pendingAvatarUrl != null && _pendingAvatarUrl!.isNotEmpty) {
      return _pendingAvatarUrl;
    }
    if (authState is AuthenticatedState) {
      final avatarUrl = authState.user.avatarUrl;
      if (avatarUrl != null && avatarUrl.trim().isNotEmpty) {
        return avatarUrl;
      }
    }
    return null;
  }

  void _onEditPictureTapped() {
    final options = <({ImageSource source, String label})>[
      (source: ImageSource.gallery, label: 'Choose from gallery'),
      (source: ImageSource.camera, label: 'Take a photo'),
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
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
                'Change profile picture',
                style: AppTextStyles.title.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            for (final option in options)
              ListTile(
                leading: Icon(
                  option.source == ImageSource.camera
                      ? Icons.photo_camera_outlined
                      : Icons.photo_library_outlined,
                  color: AppColors.primary,
                ),
                title: Text(
                  option.label,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  context.read<ImagePickerBloc>().add(
                    PickImageEvent(imageSource: option.source),
                  );
                },
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        // Reuses the shared image picker, then asks the user to confirm the
        // selection before anything is uploaded.
        BlocListener<ImagePickerBloc, ImagePickerState>(
          listener: (context, pickerState) {
            if (pickerState is ImagePickerInitial) {
              _previewShown = false;
            } else if (pickerState is ImagePickedState && !_previewShown) {
              _previewShown = true;
              final profileBloc = context.read<ProfileBloc>();
              final pickerBloc = context.read<ImagePickerBloc>();
              ImagePreviewSheet.show(
                context,
                pickerState.pickedImage,
                title: 'Profile picture',
                subtitle: 'Use this picture for your profile?',
              ).then((confirmed) {
                if (!mounted) return;
                if (confirmed == true) {
                  profileBloc.add(
                    UpdateProfilePictureEvent(pickerState.pickedImage),
                  );
                }
                // Reset in both cases so the next pick is previewed again.
                pickerBloc.add(ResetImagePickerEvent());
              });
            }
          },
        ),
        BlocListener<ProfileBloc, ProfileState>(
          listener: (context, profileState) {
            if (profileState is ProfilePictureUpdated) {
              _pendingAvatarUrl = profileState.user.avatarUrl ?? '';
            }
          },
        ),
      ],
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final avatarUrl = _resolveAvatarUrl(state);
          final isUpdating = context.select<ProfileBloc, bool>(
            (bloc) => bloc.state is ProfilePictureUpdating,
          );

          return Column(
            children: [
              // Profile Image with Edit Button
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: AppColors.primaryFixed,
                      backgroundImage: avatarUrl == null
                          ? null
                          : NetworkImage(avatarUrl),
                      child: avatarUrl == null
                          ? Text(
                              _initialFor(state),
                              style: AppTextStyles.heading.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          : null,
                    ),
                    if (isUpdating)
                      Positioned.fill(
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.onPrimary,
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: isUpdating ? null : () => _onEditPictureTapped(),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.edit_sharp,
                            color: AppColors.onPrimary,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Name
              BlocBuilder<ProfileBloc, ProfileState>(
                builder: (context, profileState) {
                  return Center(
                    child: state is AuthenticatedState
                        ? Text(
                            profileState is UsernameUpdated
                                ? profileState.newUsername
                                : state.user.displayName,
                            style: AppTextStyles.heading,
                          )
                        : Text('Guest', style: AppTextStyles.heading),
                  );
                },
              ),
              const SizedBox(height: 4),
              // Handle
              Center(
                child: state is AuthenticatedState
                    ? Text(
                        '@${state.user.githubUsername}',
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.outline,
                        ),
                      )
                    : Text(
                        '@guest',
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.outline,
                        ),
                      ),
              ),
              const SizedBox(height: 16),
              // Badges Row
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Badge 1: Workspace Admin
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryFixed,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.workspace_premium,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          state is AuthenticatedState
                              ? (state.user.ownOrganizations?.isNotEmpty ??
                                        false)
                                    ? 'Workspace Admin'
                                    : "Workspace Member"
                              : "Guest",
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Badge 2: Premium Plan
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.successContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.star,
                          size: 16,
                          color: AppColors.onSuccessContainer,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Premium Plan',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.onSuccessContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  /// Fallback letter shown while the user has no avatar url.
  String _initialFor(AuthState state) {
    if (state is AuthenticatedState) {
      final name = state.user.displayName.trim();
      if (name.isNotEmpty) return name[0].toUpperCase();
      final handle = state.user.githubUsername.trim();
      if (handle.isNotEmpty) return handle[0].toUpperCase();
    }
    return '?';
  }
}
