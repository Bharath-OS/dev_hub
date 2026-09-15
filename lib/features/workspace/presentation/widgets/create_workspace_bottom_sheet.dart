import 'dart:io';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart'
    hide WorkspaceCreated;
import 'package:dev_hub/features/workspace/domain/entity/github_repository_entity.dart';
import 'package:dev_hub/shared/presentation/bloc/picture_bloc/image_picker_bloc.dart';
import 'package:dev_hub/shared/presentation/widgets/image_preview_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../bloc/repository_bloc.dart';
import '../../bloc/workspace_bloc.dart';
import '../../domain/entity/workspace_entity.dart';

class CreateWorkspaceBottomSheet extends StatefulWidget {
  const CreateWorkspaceBottomSheet({super.key});

  @override
  State<CreateWorkspaceBottomSheet> createState() =>
      _CreateWorkspaceBottomSheetState();
}

class _CreateWorkspaceBottomSheetState
    extends State<CreateWorkspaceBottomSheet> {
  final TextEditingController _nameController = TextEditingController();
  GitHubRepositoryEntity? _selectedRepo;
  String? _orgName;
  late ImagePickerBloc _imagePickerBloc;
  bool _previewShown = false;

  @override
  void initState() {
    super.initState();
    _imagePickerBloc = context.read<ImagePickerBloc>();
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthenticatedState) {
      _orgName = authState.user.currentOrganizationLogin;
    }

    if (_orgName != null) {
      if (context.read<RepositoryBloc>().state is! RepositoriesLoaded) {
        context.read<RepositoryBloc>().add(GetRepositoriesEvent(_orgName!));
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _imagePickerBloc.add(ResetImagePickerEvent());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title & Close Button Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Create Workspace',
                    style: AppTextStyles.title.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.headingTextColor,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Set up your workspace and connect it with a project repository.',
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

        // Workspace Icon Section
        Text(
          'Workspace Icon',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.headingTextColor,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),

        // Single Icon & Upload Button
        BlocConsumer<ImagePickerBloc, ImagePickerState>(
          listener: (context, state) {
            if (state is ImagePickingFailure) {
              showAppSnackBar(message: state.message, context: context);
            } else if (state is ImagePickerInitial) {
              _previewShown = false;
            } else if (state is ImagePickedState && !_previewShown) {
              _previewShown = true;
              ImagePreviewSheet.show(context, state.pickedImage).then((
                confirmed,
              ) {
                if (confirmed != true) {
                  _imagePickerBloc.add(ResetImagePickerEvent());
                }
              });
            }
          },
          builder: (context, state) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Selected Solid Color Icon with active ring border
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    image: state is ImagePickedState
                        ? DecorationImage(
                            image: FileImage(File(state.pickedImage.path)),
                            fit: BoxFit.cover,
                          )
                        : null,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primaryContainer,
                      width: 2,
                    ),
                  ),
                  padding: const EdgeInsets.all(2),
                  child:
                      state is ImagePickerInitial ||
                          state is ImagePickingFailure ||
                          state is ImageNotPickedState
                      ? Container(
                          decoration: const BoxDecoration(
                            color: AppColors.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _nameController.text.isEmpty
                                ? 'D'
                                : _nameController.text[0],
                            style: const TextStyle(
                              color: AppColors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: AppSpacing.md),

                // Upload Button
                Column(
                  children: [
                    GestureDetector(
                      onTap: () =>
                          context.read<ImagePickerBloc>().add(PickImageEvent()),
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

        // Workspace Name Label & Input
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

        // Project Repository Dropdown Label & Field
        Text(
          'Project Repository',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.headingTextColor,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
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
                      prefixIcon: Icon(Icons.code, color: AppColors.black),
                      prefixIconConstraints: const BoxConstraints(minWidth: 40),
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
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppRadius.mdBorderRadius,
                        borderSide: const BorderSide(color: AppColors.border),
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
                    } else if (_orgName != null) {
                      context.read<RepositoryBloc>().add(
                        GetRepositoriesEvent(_orgName!),
                      );
                    }
                  },
                  icon: Center(child: Icon(Icons.refresh)),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'If you don’t see the repository you’re looking for, please click the refresh button to reload the list.',
          style: AppTextStyles.caption.copyWith(
            fontSize: 12,
            color: AppColors.mutedTextColor,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // Create Workspace Button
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
                  state is WorkspaceLoadingState ||
                  repoState is RepositoriesLoading;

              return ElevatedButton(
                onPressed: isLoading
                    ? null
                    : () {
                        if (_nameController.text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please enter a name and select a repository.',
                              ),
                            ),
                          );
                          return;
                        }

                        final authState = context.read<AuthBloc>().state;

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
                        final orgId = authState.user.currentOrganizationId;
                        final orgLogin =
                            authState.user.currentOrganizationLogin;
                        final adminId = authState.user.id;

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
                              content: Text('Please select a repository.'),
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

                        context.read<WorkspaceActionBloc>().add(
                          CreateWorkspaceEvent(
                            WorkspaceParams(
                              name: _nameController.text,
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
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.mdBorderRadius,
                  ),
                  elevation: 0,
                ),
                child: state is WorkspaceLoadingState
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: AppColors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        'Create Workspace',
                        style: AppTextStyles.button.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
