import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/utils/entity_initials.dart';
import 'package:dev_hub/core/utils/show_alert_dialog.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_management_bottom_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../bloc/workspace_action_bloc/workspace_action_bloc.dart';

/// Workspace row for the main Workspaces list.
class WorkspaceCard extends StatelessWidget {
  final WorkspaceEntity workspace;
  final bool isActive;
  final double progress;
  final String dueDate;
  final String badgeText;
  final String userRole;
  final String userId;
  final String gitHubUsername;
  /// Called when the user confirms Leave from this list card, before the
  /// leave event is dispatched (so the list page can own failure snacks).
  final VoidCallback? onLeaveRequested;

  const WorkspaceCard({
    super.key,
    this.isActive = true,
    this.progress = 0,
    this.dueDate = '',
    this.badgeText = '',
    required this.workspace,
    required this.userRole,
    required this.userId,
    required this.gitHubUsername,
    this.onLeaveRequested,
  });

  String _initials(String name) => entityInitials(name);

  @override
  Widget build(BuildContext context) {
    // Use denormalized count only. Live stats (teams + members + all issues
    // per team) caused massive Firestore read spikes on the workspaces list.
    final teamCount = workspace.numberOfTeams;
    final memberCount = workspace.memberUids.length;
    final hasAvatar =
        workspace.avatarUrl != null && workspace.avatarUrl!.isNotEmpty;
    final subtitle = workspace.repositoryName.isNotEmpty
        ? workspace.repositoryName
        : (workspace.description.trim().isNotEmpty
              ? workspace.description.trim()
              : 'No repository linked');

    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: () {
          context.openWorkspace(workspace.id);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.pillOf(context), width: 2),
                ),
                child: _WorkspaceAvatar(
                  name: workspace.name,
                  avatarUrl: hasAvatar ? workspace.avatarUrl : null,
                  initials: _initials(workspace.name),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      workspace.name,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.headingOf(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.mutedOf(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _MetaChip(
                          icon: Icons.groups_outlined,
                          label:
                              '$teamCount ${teamCount == 1 ? 'team' : 'teams'}',
                        ),
                        _MetaChip(
                          icon: Icons.person_outline,
                          label:
                              '$memberCount ${memberCount == 1 ? 'member' : 'members'}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: 4),
              SizedBox(
                width: 40,
                height: 40,
                child: PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  iconSize: 20,
                  icon: Icon(
                    Icons.more_vert,
                    size: 20,
                    color: AppColors.mutedOf(context),
                  ),
                  onSelected: (option) async {
                    if (option == 'edit') {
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
                        title: 'Delete Workspace.',
                        description:
                            'Do you really want to delete the workspace permanently?\nBy deleting the workspace you will revoke the repository access of the members of the workspace.',
                      );
                      if (context.mounted && result == true) {
                        context.read<WorkspaceActionBloc>().add(
                          DeleteWorkspaceEvent(workspace),
                        );
                      }
                    } else if (option == 'leave_team') {
                      final result = await showAlertDialog(
                        context: context,
                        title: 'Leave Workspace',
                        description:
                            'Do you really want to leave from this workspace?',
                      );
                      if (context.mounted && result == true) {
                        onLeaveRequested?.call();
                        context.read<WorkspaceActionBloc>().add(
                          LeaveFromTheWorkspaceEvent(
                            userId: userId,
                            userRole: userRole,
                            workspaceId: workspace.id,
                            repoName: workspace.repositoryName,
                            gitHubUsername: gitHubUsername,
                          ),
                        );
                      }
                    }
                  },
                  itemBuilder: (context) => [
                    if (userRole == 'member' || userRole == 'teamLead') ...[
                      const PopupMenuItem(
                        value: 'leave_team',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.logout_rounded, size: 22),
                          title: Text('Leave workspace'),
                        ),
                      ),
                    ] else ...[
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
                          leading: Icon(
                            Icons.delete_outline_rounded,
                            size: 22,
                            color: AppColors.errorOf(context),
                          ),
                          title: Text(
                            'Delete workspace',
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.errorOf(context),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: AppRadius.fullBorderRadius,
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.accentOf(context)),
          SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.captionSmall.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.accentOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceAvatar extends StatefulWidget {
  final String name;
  final String? avatarUrl;
  final String initials;

  const _WorkspaceAvatar({
    required this.name,
    required this.avatarUrl,
    required this.initials,
  });

  @override
  State<_WorkspaceAvatar> createState() => _WorkspaceAvatarState();
}

class _WorkspaceAvatarState extends State<_WorkspaceAvatar> {
  bool _imageFailed = false;

  @override
  void didUpdateWidget(covariant _WorkspaceAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.avatarUrl != widget.avatarUrl) {
      _imageFailed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final showImage =
        widget.avatarUrl != null &&
        widget.avatarUrl!.isNotEmpty &&
        !_imageFailed;
    return CircleAvatar(
      radius: 26,
      backgroundColor: AppColors.accentOf(context),
      backgroundImage: showImage ? NetworkImage(widget.avatarUrl!) : null,
      onBackgroundImageError: showImage
          ? (_, _) {
              if (mounted) setState(() => _imageFailed = true);
            }
          : null,
      child: showImage
          ? null
          : Text(
              widget.initials,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.onAccentOf(context),
                fontWeight: FontWeight.bold,
              ),
            ),
    );
  }
}
