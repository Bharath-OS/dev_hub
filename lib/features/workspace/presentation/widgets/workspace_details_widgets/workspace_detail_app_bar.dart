import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_action_bloc/workspace_action_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_management_bottom_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WorkspaceDetailAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final WorkspaceEntity workspace;

  /// Workspace admins only: shows Edit / Delete. Everyone sees Members & details.
  final bool canManageWorkspace;

  /// Non-admins: shows Leave workspace with icon + label.
  final bool canLeaveWorkspace;
  final String leaveUserId;
  final String leaveUserRole;
  final String leaveGithubUsername;

  const WorkspaceDetailAppBar({
    super.key,
    required this.workspace,
    required this.canManageWorkspace,
    this.canLeaveWorkspace = false,
    this.leaveUserId = '',
    this.leaveUserRole = 'member',
    this.leaveGithubUsername = '',
  });

  String _getInitials(String name) {
    if (name.trim().isEmpty) return 'WS';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (name.length >= 2) return name.substring(0, 2).toUpperCase();
    return name.toUpperCase();
  }

  String get _repoLabel {
    if (workspace.repositoryName.isEmpty) return 'No repository linked';
    if (workspace.repositoryName.startsWith('http')) {
      return workspace.repositoryName;
    }
    return 'github.com/${workspace.repositoryName}';
  }

  @override
  Widget build(BuildContext context) {
    final hasAvatar =
        workspace.avatarUrl != null && workspace.avatarUrl!.isNotEmpty;

    return AppBar(
      backgroundColor: AppColors.cardOf(context),
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: AppColors.transparent,
      // Keep title between leading and actions so it flexes/ellipsizes on
      // narrow phones (390px) instead of overflowing past the menu.
      titleSpacing: AppSpacing.sm,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => context.pop(),
      ),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: AppRadius.smBorderRadius,
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: hasAvatar
                ? CachedNetworkImage(
                    imageUrl: workspace.avatarUrl!,
                    fit: BoxFit.cover,
                    width: 36,
                    height: 36,
                    placeholder: (context, url) =>
                        _Initials(text: _getInitials(workspace.name)),
                    errorWidget: (context, url, error) =>
                        _Initials(text: _getInitials(workspace.name)),
                  )
                : _Initials(text: _getInitials(workspace.name)),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  workspace.name,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.headingOf(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _repoLabel,
                  style: AppTextStyles.captionSmall.copyWith(
                    color: AppColors.mutedOf(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Workspace menu',
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (option) async {
            if (option == 'details') {
              context.openWorkspaceInfo(workspace);
            } else if (option == 'github_app') {
              context.openGitHubAppSettings(workspace.id);
            } else if (option == 'stakeholders') {
              context.openWorkspaceStakeholders(workspace);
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
            } else if (option == 'leave') {
              final result = await showAlertDialog(
                context: context,
                title: 'Leave Workspace',
                description: 'Do you really want to leave from this workspace?',
              );
              if (result == true && context.mounted) {
                context.read<WorkspaceActionBloc>().add(
                  LeaveFromTheWorkspaceEvent(
                    userId: leaveUserId,
                    userRole: leaveUserRole,
                    workspaceId: workspace.id,
                    repoName: workspace.repositoryName,
                    gitHubUsername: leaveGithubUsername,
                  ),
                );
              }
            }
          },
          itemBuilder: (BuildContext context) => [
            const PopupMenuItem(
              value: 'details',
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.info_outline_rounded, size: 22),
                title: Text('Members & details'),
              ),
            ),
            const PopupMenuItem(
              value: 'github_app',
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.hub_outlined, size: 22),
                title: Text('GitHub App'),
              ),
            ),
            if (canManageWorkspace) ...[
              const PopupMenuItem(
                value: 'stakeholders',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.groups_outlined, size: 22),
                  title: Text('Stakeholders'),
                ),
              ),
              const PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.edit_outlined, size: 22),
                  title: Text('Edit workspace'),
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    size: 22,
                    color: AppColors.error,
                  ),
                  title: Text(
                    'Delete workspace',
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
              ),
            ],
            if (canLeaveWorkspace)
              const PopupMenuItem(
                value: 'leave',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.logout_rounded, size: 22),
                  title: Text('Leave workspace'),
                ),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _Initials extends StatelessWidget {
  final String text;

  const _Initials({required this.text});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.primaryContainer,
      child: Center(
        child: Text(
          text,
          style: AppTextStyles.captionSmall.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
