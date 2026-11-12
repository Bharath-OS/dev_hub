import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/github_repository_entity.dart';
import 'package:dev_hub/shared/domain/usecase/select_profile_picture_use_case.dart';
import 'package:dev_hub/shared/presentation/bloc/picture_bloc/image_picker_bloc.dart';
import 'package:dev_hub/shared/presentation/widgets/image_preview_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/image_source_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../bloc/repository_bloc.dart';
import '../../domain/entity/workspace_entity.dart';

class WorkspaceManagementBottomSheet extends StatelessWidget {
  final String title;
  final String description;
  final bool isEditing;
  final WorkspaceEntity? workspace;

  const WorkspaceManagementBottomSheet({
    super.key,
    required this.title,
    required this.description,
    required this.isEditing,
    this.workspace,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ImagePickerBloc(
        selectPictureUseCase: context.read<SelectProfilePictureUseCase>(),
      ),
      child: _WorkspaceManagementBottomSheetBody(
        title: title,
        description: description,
        isEditing: isEditing,
        workspace: workspace,
      ),
    );
  }
}

class _WorkspaceManagementBottomSheetBody extends StatefulWidget {
  final String title;
  final String description;
  final bool isEditing;
  final WorkspaceEntity? workspace;

  const _WorkspaceManagementBottomSheetBody({
    required this.title,
    required this.description,
    required this.isEditing,
    this.workspace,
  });

  @override
  State<_WorkspaceManagementBottomSheetBody> createState() =>
      _WorkspaceManagementBottomSheetBodyState();
}

class _WorkspaceManagementBottomSheetBodyState
    extends State<_WorkspaceManagementBottomSheetBody> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  late final TextEditingController _repoDisplayController;
  GitHubRepositoryEntity? _selectedRepo;
  String? _orgName;
  bool _previewShown = false;

  Future<void> _onUploadTapped() async {
    final source = await showImageSourceSheet(
      context: context,
      title: 'Change workspace icon',
    );
    if (!mounted || source == null) return;
    context.read<ImagePickerBloc>().add(PickImageEvent(imageSource: source));
  }

  @override
  void initState() {
    super.initState();
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthenticatedState) {
      _orgName = authState.user.currentOrganizationLogin;
    }

    if (widget.workspace != null) {
      _nameController.text = widget.workspace!.name;
      if (widget.workspace!.description.isNotEmpty) {
        _descriptionController.text = widget.workspace!.description;
      }
    }
    _repoDisplayController = TextEditingController(
      text: widget.workspace?.repositoryName ?? '',
    );

    if (!widget.isEditing && _orgName != null) {
      if (context.read<RepositoryBloc>().state is! RepositoriesLoaded) {
        context.read<RepositoryBloc>().add(GetRepositoriesEvent(_orgName!));
      }
    }
  }

  bool _canSubmit() {
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();

    if (name.isEmpty) return false;

    if (widget.isEditing && widget.workspace != null) {
      final imagePickerState = context.read<ImagePickerBloc>().state;
      final hasNewImage = imagePickerState is ImagePickedState;
      final hasNameChanged = name != widget.workspace!.name;
      final hasDescriptionChanged =
          description != widget.workspace!.description;
      return hasNameChanged || hasDescriptionChanged || hasNewImage;
    }

    return _selectedRepo != null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _repoDisplayController.dispose();
    super.dispose();
  }

  Widget _buildAvatarPreview(ImagePickerState state) {
    final hasPickedImage = state is ImagePickedState;
    final existingAvatarUrl = widget.workspace?.avatarUrl;
    final hasExistingAvatar =
        existingAvatarUrl != null && existingAvatarUrl.isNotEmpty;

    DecorationImage? decorationImage;
    if (hasPickedImage) {
      decorationImage = DecorationImage(
        image: FileImage(File(state.pickedImage.path)),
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

    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        image: decorationImage,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primaryContainer,
          width: 2,
        ),
      ),
      padding: const EdgeInsets.all(2),
      child: showInitial
          ? Container(
              decoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                _nameController.text.isEmpty
                    ? 'D'
                    : _nameController.text[0].toUpperCase(),
                style: const TextStyle(
                  color: AppColors.white,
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
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: AppTextStyles.title.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.headingTextColor,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    widget.description,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.mutedTextColor,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.onSurfaceVariant),
              onPressed: () => Navigator.of(context).pop(),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        Text(
          'Workspace Icon',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.headingTextColor,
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
                const SizedBox(width: AppSpacing.md),
                Column(
                  children: [
                    GestureDetector(
                      onTap: _onUploadTapped,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.outlineVariant,
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: const Icon(
                          Icons.upload,
                          color: AppColors.onSurfaceVariant,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Upload',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.mutedTextColor,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),

        Text(
          'Workspace Name',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.headingTextColor,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _nameController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'e.g. Next Dev Project',
            hintStyle: AppTextStyles.body.copyWith(
              color: AppColors.outline,
              fontSize: 14,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: const BorderSide(color: AppColors.primaryContainer),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        Text(
          'Workspace Description (optional)',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.headingTextColor,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          maxLines: 3,
          controller: _descriptionController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'What is this workspace for?',
            hintStyle: AppTextStyles.body.copyWith(
              color: AppColors.outline,
              fontSize: 14,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: const BorderSide(color: AppColors.primaryContainer),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        Text(
          'Project Repository',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.headingTextColor,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (widget.isEditing)
          TextField(
            enabled: false,
            controller: _repoDisplayController,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.code, color: AppColors.black),
              prefixIconConstraints: const BoxConstraints(minWidth: 40),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: AppRadius.mdBorderRadius,
                borderSide: const BorderSide(color: AppColors.border),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.mdBorderRadius,
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          )
        else
          BlocBuilder<RepositoryBloc, RepositoryState>(
            buildWhen: (previous, current) =>
                current is RepositoriesLoading ||
                current is RepositoriesLoaded ||
                current is RepositoriesFailure,
            builder: (context, state) {
              if (state is RepositoriesLoading) {
                return const LinearProgressIndicator();
              }

              List<GitHubRepositoryEntity> repos = [];
              if (state is RepositoriesLoaded) {
                repos = state.repositories;
              }

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: DropdownButtonFormField<GitHubRepositoryEntity>(
                      isExpanded: true,
                      initialValue: _selectedRepo,
                      icon: const Icon(
                        Icons.keyboard_arrow_down,
                        color: AppColors.onSurfaceVariant,
                      ),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.code,
                          color: AppColors.black,
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 40,
                        ),
                        hintText: repos.isEmpty
                            ? 'No Repositories Found'
                            : 'Select Repository',
                        hintStyle: AppTextStyles.body.copyWith(
                          color: AppColors.mutedTextColor,
                          fontSize: 14,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.mdBorderRadius,
                          borderSide: const BorderSide(
                            color: AppColors.border,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: AppRadius.mdBorderRadius,
                          borderSide: const BorderSide(
                            color: AppColors.border,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: AppRadius.mdBorderRadius,
                          borderSide: const BorderSide(
                            color: AppColors.primaryContainer,
                          ),
                        ),
                      ),
                      items: repos.map((repo) {
                        return DropdownMenuItem<GitHubRepositoryEntity>(
                          value: repo,
                          child: Text(
                            repo.fullName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedRepo = val;
                        });
                      },
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: () {
                      if (_orgName == null) {
                        final state = context.read<AuthBloc>().state;
                        if (state is AuthenticatedState) {
                          _orgName = state.user.currentOrganizationLogin;
                        }
                      }
                      if (_orgName != null) {
                        context.read<RepositoryBloc>().add(
                          GetRepositoriesEvent(_orgName!),
                        );
                      }
                    },
                    icon: const Center(child: Icon(Icons.refresh)),
                  ),
                ],
              );
            },
          ),
        if (!widget.isEditing) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'If you don’t see the repository you’re looking for, please click the refresh button to reload the list.',
            style: AppTextStyles.caption.copyWith(
              fontSize: 12,
              color: AppColors.mutedTextColor,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),

        SizedBox(
          width: double.infinity,
          height: AppHeights.buttonHeight,
          child: BlocConsumer<WorkspaceActionBloc, WorkspaceActionState>(
            listener: (context, state) {
              if (state is WorkspaceCreated) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Workspace created successfully!'),
                    backgroundColor: AppColors.success,
                  ),
                );
                Navigator.of(context).pop();
              } else if (state is WorkspaceEditedState) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Workspace updated successfully!'),
                    backgroundColor: AppColors.success,
                  ),
                );
                Navigator.of(context).pop();
              } else if (state is WorkspaceActionFailure) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.error),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            builder: (context, state) {
              final repoState = context.read<RepositoryBloc>().state;
              final isLoading =
                  state is WorkspaceActionLoading ||
                  state is WorkspaceEditingState ||
                  (!widget.isEditing && repoState is RepositoriesLoading);

              return BlocBuilder<ImagePickerBloc, ImagePickerState>(
                builder: (context, imageState) {
                  return ListenableBuilder(
                    listenable: Listenable.merge([
                      _nameController,
                      _descriptionController,
                    ]),
                    builder: (context, child) {
                      final isEnabled = _canSubmit();

                      return ElevatedButton(
                        onPressed: (isLoading || !isEnabled)
                            ? null
                            : () {
                            final name = _nameController.text.trim();
                            final description =
                                _descriptionController.text.trim();

                            if (name.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please enter a workspace name.',
                                  ),
                                ),
                              );
                              return;
                            }

                            final imagePickerState = context
                                .read<ImagePickerBloc>()
                                .state;
                            final XFile? avatarFile =
                                imagePickerState is ImagePickedState
                                ? imagePickerState.pickedImage
                                : null;

                            if (widget.isEditing) {
                              final workspace = widget.workspace!;
                              final hasNameChanged = name != workspace.name;
                              final hasDescriptionChanged =
                                  description != workspace.description;
                              final hasNewImage = avatarFile != null;

                              if (!hasNameChanged &&
                                  !hasDescriptionChanged &&
                                  !hasNewImage) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('No changes detected'),
                                  ),
                                );
                                return;
                              }

                              context.read<WorkspaceActionBloc>().add(
                                ModifyWorkspaceEvent(
                                  WorkspaceParams(
                                    id: workspace.id,
                                    name: name,
                                    description: description,
                                    avatarFile: avatarFile,
                                    updatedAt: DateTime.now(),
                                  ),
                                ),
                              );
                            } else {
                              final authState = context
                                  .read<AuthBloc>()
                                  .state;

                              if (authState is! AuthenticatedState) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Failed to retrieve organization details. Please re-login.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              final orgId =
                                  authState.user.currentOrganizationId;
                              final orgLogin =
                                  authState.user.currentOrganizationLogin;
                              final adminId = authState.user.githubId
                                  .toString();

                              if (orgId == null || orgLogin == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Failed to retrieve organization details. Please re-login.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              if (_selectedRepo == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please select a repository.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              context.read<WorkspaceActionBloc>().add(
                                CreateWorkspaceEvent(
                                  WorkspaceParams(
                                    name: name,
                                    description: description.isEmpty
                                        ? null
                                        : description,
                                    id: DateTime.now().millisecondsSinceEpoch
                                        .toString(),
                                    orgId: orgId,
                                    githubOrgLogin: orgLogin,
                                    repositoryName: _selectedRepo!.fullName,
                                    adminId: adminId,
                                    avatarFile: avatarFile,
                                    createdAt: DateTime.now(),
                                    updatedAt: DateTime.now(),
                                  ),
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryContainer,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.mdBorderRadius,
                      ),
                      elevation: 0,
                    ),
                    child:
                        state is WorkspaceActionLoading ||
                            state is WorkspaceEditingState
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: AppColors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            widget.title,
                            style: AppTextStyles.button.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
