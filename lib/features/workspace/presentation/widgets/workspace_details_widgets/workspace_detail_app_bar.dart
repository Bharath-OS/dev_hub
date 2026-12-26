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

  @override
  Widget build(BuildContext context) {
    final hasAvatar =
        workspace.avatarUrl != null && workspace.avatarUrl!.isNotEmpty;

    return AppBar(
      backgroundColor: AppColors.cardOf(context),
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: AppColors.transparent,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => context.pop(),
      ),
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Workspace menu',
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (option) async {
            if (option == 'details') {
              context.openWorkspaceInfo(workspace);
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
              const PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    size: 22,
                    color: AppColors.error,
                  ),
                  title: Text(
                    'Delete workspace',
                    style: TextStyle(color: AppColors.error),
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
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(72),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            12,
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: AppRadius.mdBorderRadius,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryContainer.withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: hasAvatar
                    ? CachedNetworkImage(
                        imageUrl: workspace.avatarUrl!,
                        fit: BoxFit.cover,
                        width: 52,
                        height: 52,
                        placeholder: (context, url) =>
                            _Initials(text: _getInitials(workspace.name)),
                        errorWidget: (context, url, error) =>
                            _Initials(text: _getInitials(workspace.name)),
                      )
                    : _Initials(text: _getInitials(workspace.name)),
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
                        fontWeight: FontWeight.w800,
                        color: AppColors.headingOf(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(
                          Icons.code_rounded,
                          size: 14,
                          color: AppColors.mutedOf(context),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            workspace.repositoryName.startsWith('http')
                                ? workspace.repositoryName
                                : 'github.com/${workspace.repositoryName}',
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.mutedOf(context),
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
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 72);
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
          style: AppTextStyles.title.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
    );
  }
}
