import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/shared/domain/usecase/select_profile_picture_use_case.dart';
import 'package:dev_hub/shared/presentation/bloc/picture_bloc/image_picker_bloc.dart';
import 'package:dev_hub/shared/presentation/widgets/entity_avatar_upload_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../bloc/teams_bloc.dart';

class TeamManagementBottomSheet extends StatelessWidget {
  final String orgName;
  final String workspaceId;
  final String title;
  final String description;
  final String repoFullName;
  final bool isEditing;
  final TeamEntity? team;
  final int currentTeamCount;

  const TeamManagementBottomSheet({
    super.key,
    required this.title,
    required this.description,
    required this.orgName,
    required this.workspaceId,
    required this.repoFullName,
    required this.isEditing,
    this.team,
    required this.currentTeamCount,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ImagePickerBloc(
        selectPictureUseCase: context.read<SelectProfilePictureUseCase>(),
      ),
      child: _TeamManagementBottomSheetBody(
        title: title,
        description: description,
        orgName: orgName,
        workspaceId: workspaceId,
        repoFullName: repoFullName,
        isEditing: isEditing,
        team: team,
        currentTeamCount: currentTeamCount,
      ),
    );
  }
}

class _TeamManagementBottomSheetBody extends StatefulWidget {
  final String orgName;
  final String workspaceId;
  final String title;
  final String description;
  final String repoFullName;
  final bool isEditing;
  final TeamEntity? team;
  final int currentTeamCount;

  const _TeamManagementBottomSheetBody({
    required this.title,
    required this.description,
    required this.orgName,
    required this.workspaceId,
    required this.repoFullName,
    required this.isEditing,
    this.team,
    required this.currentTeamCount,
  });

  @override
  State<_TeamManagementBottomSheetBody> createState() =>
      _TeamManagementBottomSheetBodyState();
}

class _TeamManagementBottomSheetBodyState
    extends State<_TeamManagementBottomSheetBody> {
  final _teamNameController = TextEditingController();
  final _teamDescriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.team != null) {
      _teamNameController.text = widget.team!.name;
      if (widget.team!.description.isNotEmpty) {
        _teamDescriptionController.text = widget.team!.description;
      }
    }
  }

  @override
  void dispose() {
    _teamNameController.dispose();
    _teamDescriptionController.dispose();
    super.dispose();
  }

  bool _canSubmit() {
    final name = _teamNameController.text.trim();
    final description = _teamDescriptionController.text.trim();

    if (name.isEmpty) return false;

    if (widget.isEditing && widget.team != null) {
      final imagePickerState = context.read<ImagePickerBloc>().state;
      final hasNewImage = imagePickerState is ImagePickedState;
      final hasNameChanged = name != widget.team!.name;
      final hasDescriptionChanged = description != widget.team!.description;
      return hasNameChanged || hasDescriptionChanged || hasNewImage;
    }

    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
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
                      color: AppColors.headingOf(context),
                    ),
                  ),
                  SizedBox(height: AppSpacing.xs),
                  Text(
                    widget.description,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.mutedOf(context),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.close, color: AppColors.mutedOf(context)),
              onPressed: () => Navigator.of(context).pop(),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        EntityAvatarUploadField(
          label: 'Team Icon',
          sourceSheetTitle: 'Change team icon',
          existingAvatarUrl: widget.team?.avatarUrl,
          initialsBuilder: () => _teamNameController.text.trim(),
        ),
        SizedBox(height: AppSpacing.lg),

        Text(
          'Team Name',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.headingOf(context),
            fontSize: 14,
          ),
        ),
        SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _teamNameController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'e.g. Frontend Team',
            hintStyle: AppTextStyles.body.copyWith(
              color: AppColors.mutedOf(context),
              fontSize: 14,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(color: AppColors.borderOf(context)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(color: AppColors.borderOf(context)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(color: AppColors.accentOf(context)),
            ),
          ),
        ),
        SizedBox(height: AppSpacing.lg),

        Text(
          'Team Description (optional)',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.headingOf(context),
            fontSize: 14,
          ),
        ),
        SizedBox(height: AppSpacing.sm),
        TextField(
          maxLines: 3,
          controller: _teamDescriptionController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'What will this team work on?',
            hintStyle: AppTextStyles.body.copyWith(
              color: AppColors.mutedOf(context),
              fontSize: 14,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(color: AppColors.borderOf(context)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(color: AppColors.borderOf(context)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdBorderRadius,
              borderSide: BorderSide(color: AppColors.accentOf(context)),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        SizedBox(
          width: double.infinity,
          height: AppHeights.buttonHeight,
          child: BlocConsumer<TeamsBloc, TeamsState>(
            listener: (context, state) {
              if (state is TeamCreatedState || state is TeamUpdatedState) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      state is TeamCreatedState
                          ? '${state.team.name} Team is created successfully.'
                          : 'Team is updated successfully.',
                    ),
                    backgroundColor: AppColors.success,
                  ),
                );
                FocusScope.of(context).unfocus();
                Navigator.of(context).pop();
              } else if (state is TeamFailure) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            builder: (context, state) {
              final isLoading = state is LoadingState;

              return BlocBuilder<ImagePickerBloc, ImagePickerState>(
                builder: (context, imagePickerState) {
                  final isEnabled = _canSubmit();
                  final XFile? avatarFile = imagePickerState is ImagePickedState
                      ? imagePickerState.pickedImage
                      : null;

                  return ElevatedButton(
                    onPressed: (isLoading || !isEnabled)
                        ? null
                        : () {
                            final name = _teamNameController.text.trim();
                            final description =
                                _teamDescriptionController.text.trim();
                            if (name.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please enter a team name'),
                                ),
                              );
                              return;
                            }
                            if (widget.isEditing) {
                              final hasNameChanged =
                                  name != widget.team!.name;
                              final hasDescriptionChanged =
                                  description != widget.team!.description;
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
                              context.read<TeamsBloc>().add(
                                UpdateTeamEvent(
                                  originalTeamEntity: widget.team!,
                                  teamName: name,
                                  teamDescription: description.isEmpty
                                      ? null
                                      : description,
                                  orgName: widget.orgName,
                                  teamSlug: widget.team!.githubTeamSlug,
                                  avatarFile: avatarFile,
                                ),
                              );
                            } else {
                              final authState =
                                  context.read<AuthBloc>().state;
                              final user = authState is AuthenticatedState
                                  ? authState.user
                                  : null;
                              context.read<TeamsBloc>().add(
                                CreateTeamEvent(
                                  orgName: widget.orgName,
                                  teamName: name,
                                  repoFullName: widget.repoFullName,
                                  workspaceId: widget.workspaceId,
                                  currentTeamCount: widget.currentTeamCount,
                                  description: description.isEmpty
                                      ? null
                                      : description,
                                  creatorGithubId: user != null
                                      ? '${user.githubId}'
                                      : null,
                                  creatorUsername: user?.githubUsername,
                                  creatorDisplayName: user?.displayName,
                                  creatorAvatarUrl: user?.avatarUrl,
                                  creatorEmail: user?.email,
                                  avatarFile: avatarFile,
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryFillOf(context),
                      foregroundColor: AppColors.onPrimaryFillOf(context),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.mdBorderRadius,
                      ),
                      elevation: 0,
                    ),
                    child: state is LoadingState
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: AppColors.onPrimaryFillOf(context),
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            widget.title,
                            style: AppTextStyles.button.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onPrimaryFillOf(context),
                            ),
                          ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
