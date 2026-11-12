import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/features/milestone/presentation/milestone_list_screen.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_management_bottom_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WorkspaceDetailAppBar extends StatelessWidget implements PreferredSizeWidget {
  final WorkspaceEntity workspace;

  /// Workspace admins only: shows Edit / Delete. Developers see Milestones only.
  final bool canManageWorkspace;

  const WorkspaceDetailAppBar({
    super.key,
    required this.workspace,
    required this.canManageWorkspace,
  });

  String _getInitials(String name) {
    if (name.trim().isEmpty) return 'WS';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (name.length >= 2) {
      return name.substring(0, 2).toUpperCase();
    } else {
      return name.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasAvatar = workspace.avatarUrl != null && workspace.avatarUrl!.isNotEmpty;

    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.black),
        onPressed: () => Navigator.of(context).pop(),
      ),
      actions: [
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: AppColors.black),
          onSelected: (option) async {
            if (option == 'milestones') {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => MilestoneListScreen(workspace: workspace),
                ),
              );
            } else if (option == 'edit') {
              CustomBottomSheet.show(
                context: context,
                child: WorkspaceManagementBottomSheet(
                  title: 'Edit Workspace',
                  description: 'Update your workspace details.',
                  isEditing: true,
                  workspace: workspace,
                ),
              );
            } else if (option == 'delete') {
              final result = await showAlertDialog(
                context: context,
                title: 'Delete Workspace',
                description:
                    'Do you really want to delete the workspace permanently?\nBy deleting the workspace you will revoke the repository access of the members of the workspace.',
              );
              if (result != null && result && context.mounted) {
                context.read<WorkspaceActionBloc>().add(
                      DeleteWorkspaceEvent(workspace),
                    );
              }
            }
          },
          itemBuilder: (BuildContext context) => [
            const PopupMenuItem(
              value: 'milestones',
              child: Text('View Milestones'),
            ),
            if (canManageWorkspace) ...[
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              const PopupMenuItem(
                value: 'delete',
                child: Text('Delete', style: TextStyle(color: AppColors.error)),
              ),
            ],
          ],
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 4.0),
          child: Row(
            children: [
              // Avatar box with cached image / fallback initials
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: AppRadius.mdBorderRadius,
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: hasAvatar
                    ? CachedNetworkImage(
                        imageUrl: workspace.avatarUrl!,
                        fit: BoxFit.cover,
                        width: 52,
                        height: 52,
                        placeholder: (context, url) => Container(
                          color: AppColors.primaryContainer,
                          child: Center(
                            child: Text(
                              _getInitials(workspace.name),
                              style: AppTextStyles.title.copyWith(
                                color: AppColors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: AppColors.primaryContainer,
                          child: Center(
                            child: Text(
                              _getInitials(workspace.name),
                              style: AppTextStyles.title.copyWith(
                                color: AppColors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),
                      )
                    : Text(
                        _getInitials(workspace.name),
                        style: AppTextStyles.title.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      workspace.name,
                      style: AppTextStyles.heading.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.headingTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.insert_drive_file_outlined,
                          size: 14,
                          color: AppColors.mutedTextColor,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            workspace.repositoryName.startsWith('http')
                                ? workspace.repositoryName
                                : 'github.com/${workspace.repositoryName}',
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.mutedTextColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 64);
}
