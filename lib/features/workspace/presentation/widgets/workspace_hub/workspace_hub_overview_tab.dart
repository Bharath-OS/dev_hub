import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_hub_providers.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_overall_progress_card.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_progress_header.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/workspace_stakeholders_quick_entry.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/workspace_announcements_section.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WorkspaceHubOverviewTab extends ConsumerWidget {
  final WorkspaceEntity workspace;
  final List<TeamEntity> teams;
  final MilestoneEntity? activeMilestone;
  final int remainingOpen;
  final VoidCallback onViewMilestones;

  const WorkspaceHubOverviewTab({
    super.key,
    required this.workspace,
    required this.teams,
    required this.activeMilestone,
    required this.remainingOpen,
    required this.onViewMilestones,
  });

  WorkspaceHubContext get _ctx =>
      WorkspaceHubContext(workspaceId: workspace.id, teams: teams);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(workspaceTaskProgressProvider(_ctx));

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
        const SizedBox(height: AppSpacing.md),
        WorkspaceAnnouncementsSection(workspace: workspace),
        const SizedBox(height: AppSpacing.lg),
        WorkspaceStakeholdersQuickEntry(workspace: workspace),
      ],
    );
  }
}
