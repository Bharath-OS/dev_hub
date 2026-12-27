import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_hub_providers.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_overall_progress_card.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_progress_header.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_quick_actions_grid.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/team_picker_sheet.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/workspace_stakeholders_quick_entry.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/workspace_announcements_section.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WorkspaceHubOverviewTab extends ConsumerWidget {
  final WorkspaceEntity workspace;
  final List<TeamEntity> teams;
  final String userId;
  final String githubUsername;
  final MilestoneEntity? activeMilestone;
  final int remainingOpen;
  final VoidCallback onViewMilestones;
  final VoidCallback onCreateTeam;
  final VoidCallback? onOpenTeams;

  const WorkspaceHubOverviewTab({
    super.key,
    required this.workspace,
    required this.teams,
    required this.userId,
    required this.githubUsername,
    required this.activeMilestone,
    required this.remainingOpen,
    required this.onViewMilestones,
    required this.onCreateTeam,
    this.onOpenTeams,
  });

  WorkspaceHubContext get _ctx =>
      WorkspaceHubContext(workspaceId: workspace.id, teams: teams);

  Future<void> _openCreateTask(BuildContext context) async {
    if (teams.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a team before adding tasks.')),
      );
      return;
    }
    final team = await TeamPickerSheet.show(
      context,
      teams: teams,
      title: 'Create task in',
    );
    if (team == null || !context.mounted) return;
    CustomBottomSheet.show(
      context: context,
      child: CreateTaskBottomSheet(team: team),
    );
  }

  Future<void> _openKanban(BuildContext context) async {
    if (teams.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Join or create a team to open Kanban.')),
      );
      return;
    }
    final team = await TeamPickerSheet.show(
      context,
      teams: teams,
      title: 'Open Kanban board',
    );
    if (team == null || !context.mounted) return;
    context.openTeamTasks(
      team: team,
      workspace: workspace,
      githubUsername: githubUsername,
      initialBoardView: true,
    );
  }

  void _openSettings(BuildContext context) {
    context.openWorkspaceInfo(workspace);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(workspaceTaskProgressProvider(_ctx));
    final canManage = AccessControl.isWorkspaceAdmin(
      workspace: workspace,
      githubId: userId,
    );
    final authorName = githubUsername.isNotEmpty ? githubUsername : 'Member';

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      children: [
        WorkspaceOverallProgressCard(progress: progress),
        const SizedBox(height: AppSpacing.md),
        WorkspaceProgressHeader(
          progress: activeMilestone?.progress ?? 0,
          milestoneName: activeMilestone?.title ?? 'No active milestone',
          remainingTasks: remainingOpen,
          linkedTaskCount: activeMilestone?.totalIssueCount ?? 0,
          hasMilestone: activeMilestone != null,
          isOverdue: activeMilestone?.isOverdue ?? false,
          onViewAll: onViewMilestones,
        ),
        const SizedBox(height: AppSpacing.lg),
        WorkspaceQuickActionsGrid(
          workspace: workspace,
          onCreateTeam: onCreateTeam,
          onOpenTeams: onOpenTeams,
          onCreateTask: () => _openCreateTask(context),
          onOpenKanban: () => _openKanban(context),
          onMilestones: onViewMilestones,
          onSettings: () => _openSettings(context),
          onOpenMembers: () => _openSettings(context),
          onViewMilestones: onViewMilestones,
          onOpenRepository: () => _openSettings(context),
        ),
        const SizedBox(height: AppSpacing.lg),
        // PR #47: labeled stakeholders entry (do not also put in Quick Actions).
        WorkspaceStakeholdersQuickEntry(workspace: workspace),
        const SizedBox(height: AppSpacing.md),
        WorkspaceAnnouncementsSection(
          workspaceId: workspace.id,
          canManage: canManage,
          authorUid: userId,
          authorName: authorName,
        ),
      ],
    );
  }
}
