import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/features/membership/presentation/member%20invitation/pages/invite_member_sheet.dart';
import 'package:dev_hub/features/teams_management/presentation/widgets/team_management_bottom_sheet.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Overview quick actions linking to existing hub screens/sheets only.
class WorkspaceQuickActionsGrid extends StatelessWidget {
  final WorkspaceEntity workspace;
  final VoidCallback? onCreateTeam;
  final VoidCallback? onOpenTeams;
  final VoidCallback? onCreateTask;
  final VoidCallback? onOpenKanban;
  final VoidCallback? onSettings;
  final VoidCallback? onOpenMembers;
  final VoidCallback? onMilestones;
  final VoidCallback? onViewMilestones;
  final VoidCallback? onOpenRepository;

  const WorkspaceQuickActionsGrid({
    super.key,
    required this.workspace,
    this.onCreateTeam,
    this.onOpenTeams,
    this.onCreateTask,
    this.onOpenKanban,
    this.onSettings,
    this.onOpenMembers,
    this.onMilestones,
    this.onViewMilestones,
    this.onOpenRepository,
  });

  void _openInvite(BuildContext context) {
    CustomBottomSheet.show(
      context: context,
      child: InviteMemberSheet(workspace: workspace),
    );
  }

  void _openCreateTeam(BuildContext context) {
    if (onCreateTeam != null) {
      onCreateTeam!();
      return;
    }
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
  }

  @override
  Widget build(BuildContext context) {
    final actions = [
      _QuickActionItem(
        icon: Icons.groups_outlined,
        iconColor: AppColors.accentOf(context),
        bgColor: AppColors.quickActionBlueOf(context),
        label: 'Teams',
        onTap: () {
          if (onOpenTeams != null) {
            onOpenTeams!();
          } else {
            _openCreateTeam(context);
          }
        },
      ),
      _QuickActionItem(
        icon: Icons.person_add_outlined,
        iconColor: AppColors.quickActionInviteIconOf(context),
        bgColor: AppColors.quickActionOrangeOf(context),
        label: 'Invite',
        onTap: () => _openInvite(context),
      ),
      _QuickActionItem(
        icon: Icons.people_outline,
        iconColor: AppColors.mutedOf(context),
        bgColor: AppColors.quickActionGrayOf(context),
        label: 'Members',
        onTap:
            onOpenMembers ??
            onSettings ??
            () => context.openWorkspaceInfo(workspace),
      ),
      // PR #50: Create Task stays on overview Quick Actions.
      _QuickActionItem(
        icon: Icons.assignment_turned_in_outlined,
        iconColor: AppColors.infoOf(context),
        bgColor: AppColors.quickActionSkyOf(context),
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
        key: const Key('quick-action-kanban'),
        icon: Icons.view_kanban_rounded,
        iconColor: AppColors.quickActionTaskIconOf(context),
        bgColor: AppColors.quickActionSkyOf(context),
        label: 'Kanban board',
        onTap:
            onOpenKanban ??
            () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Join or create a team to open Kanban.'),
                ),
              );
            },
      ),
      // Single Milestones tile (#50 key / onMilestones).
      // Stakeholders stay on overview via WorkspaceStakeholdersQuickEntry (#47).
      _QuickActionItem(
        key: const Key('entry-quick-milestones'),
        icon: Icons.flag_outlined,
        iconColor: AppColors.quickActionTaskIconOf(context),
        bgColor: AppColors.quickActionSkyOf(context),
        label: 'Milestones',
        onTap:
            onMilestones ??
            onViewMilestones ??
            () => context.openWorkspaceMilestones(workspace),
      ),
      _QuickActionItem(
        icon: Icons.code_rounded,
        iconColor: AppColors.mutedOf(context),
        bgColor: AppColors.quickActionGrayOf(context),
        label: 'Repository',
        onTap: onOpenRepository ?? () => context.openWorkspaceInfo(workspace),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: AppTextStyles.title.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.headingOf(context),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final crossAxisCount = width >= 720 ? 3 : 2;
            final spacing = AppSpacing.sm + 4;
            final tileWidth =
                (width - spacing * (crossAxisCount - 1)) / crossAxisCount;
            // Icon(40) + gaps + label + vertical padding ≈ 100px content.
            // Derive aspect so tiles never overflow at mid desktop widths
            // (e.g. 900px) while staying flatter on very wide layouts.
            const minTileHeight = 104.0;
            final maxAspect = width < 400
                ? 1.55
                : width >= 1280
                ? 3.2
                : width >= 960
                ? 2.8
                : 1.9;
            final aspectFromHeight = tileWidth / minTileHeight;
            final childAspectRatio = aspectFromHeight < maxAspect
                ? aspectFromHeight
                : maxAspect;
            return GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: actions.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: spacing,
                mainAxisSpacing: spacing,
                childAspectRatio: childAspectRatio,
              ),
              itemBuilder: (context, index) =>
                  _QuickActionTile(item: actions[index]),
            );
          },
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
      key: item.key,
      button: true,
      label: item.label,
      child: Material(
        color: AppColors.cardOf(context),
        borderRadius: AppRadius.mdBorderRadius,
        child: InkWell(
          onTap: item.onTap,
          borderRadius: AppRadius.mdBorderRadius,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdBorderRadius,
              border: Border.all(color: AppColors.borderOf(context)),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.shadowSubtle,
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: item.bgColor,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(item.icon, size: 20, color: item.iconColor),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  item.label,
                  style: AppTextStyles.captionSmall.copyWith(
                    fontWeight: FontWeight.w700,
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
      ),
    );
  }
}
