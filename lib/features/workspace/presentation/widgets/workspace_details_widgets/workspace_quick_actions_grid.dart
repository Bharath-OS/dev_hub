import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/invite_member_sheet.dart';
import 'package:dev_hub/features/teams_management/presentation/widgets/team_management_bottom_sheet.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';

class WorkspaceQuickActionsGrid extends StatelessWidget {
  final WorkspaceEntity workspace;
  final VoidCallback? onCreateTeam;
  final VoidCallback? onCreateTask;
  final VoidCallback? onMilestones;
  final VoidCallback? onSettings;

  const WorkspaceQuickActionsGrid({
    super.key,
    required this.workspace,
    this.onCreateTeam,
    this.onCreateTask,
    this.onMilestones,
    this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    final actions = [
      _QuickActionItem(
        icon: Icons.group_add_outlined,
        iconColor: AppColors.overviewGradientStart,
        bgColor: AppColors.quickActionBlue,
        label: 'Create Team',
        onTap:
            onCreateTeam ??
            () {
              CustomBottomSheet.show(
                context: context,
                child: TeamManagementBottomSheet(
                  title: 'Create Team',
                  description: 'Organize members and manage permissions.',
                  orgName: workspace.githubOrgLogin,
                  workspaceId: workspace.id,
                  repoFullName: workspace.repositoryName,
                  isEditing: false,
                  currentTeamCount: workspace.numberOfTeams,
                ),
              );
            },
      ),
      _QuickActionItem(
        icon: Icons.person_add_outlined,
        iconColor: AppColors.warning,
        bgColor: AppColors.quickActionOrange,
        label: 'Invite Member',
        onTap: () {
          CustomBottomSheet.show(
            context: context,
            child: InviteMemberSheet(workspace: workspace),
          );
        },
      ),
      _QuickActionItem(
        icon: Icons.assignment_turned_in_outlined,
        iconColor: AppColors.info,
        bgColor: AppColors.quickActionSky,
        label: 'Create Task',
        onTap:
            onCreateTask ??
            () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Join or create a team to add tasks.'),
                ),
              );
            },
      ),
      _QuickActionItem(
        key: const Key('entry-quick-milestones'),
        icon: Icons.flag_outlined,
        iconColor: AppColors.primary,
        bgColor: AppColors.pillBackground,
        label: 'Milestones',
        onTap: onMilestones ?? () {},
      ),
      _QuickActionItem(
        icon: Icons.settings_outlined,
        iconColor: AppColors.secondary,
        bgColor: AppColors.quickActionGray,
        label: 'Workspace Settings',
        onTap: onSettings ?? () {},
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: AppTextStyles.title.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.headingOf(context),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: actions.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: AppSpacing.sm + 4,
            mainAxisSpacing: AppSpacing.sm + 4,
            childAspectRatio: 1.35,
          ),
          itemBuilder: (context, index) =>
              _QuickActionTile(item: actions[index]),
        ),
      ],
    );
  }
}

class _QuickActionItem {
  final Key? key;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String label;
  final VoidCallback onTap;

  const _QuickActionItem({
    this.key,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.label,
    required this.onTap,
  });
}

class _QuickActionTile extends StatelessWidget {
  final _QuickActionItem item;

  const _QuickActionTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: item.label,
      child: GestureDetector(
        key: item.key,
        onTap: item.onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.cardOf(context),
            borderRadius: AppRadius.mdBorderRadius,
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: item.bgColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(item.icon, size: 22, color: item.iconColor),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                item.label,
                style: AppTextStyles.caption.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.headingOf(context),
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
