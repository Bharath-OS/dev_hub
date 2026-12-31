import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/layout/fab_scroll_padding.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:dev_hub/core/utils/access_control.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_list_tile.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/domain/workspace_focus_tasks.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_hub_providers.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_hub/team_picker_sheet.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The few open workspace tasks that need attention first.
class WorkspaceHubTasksTab extends ConsumerStatefulWidget {
  final WorkspaceEntity workspace;
  final List<TeamEntity> teams;
  final String githubUsername;

  /// Viewer's GitHub id, used to decide whether they can create tasks.
  final String userId;

  const WorkspaceHubTasksTab({
    super.key,
    required this.workspace,
    required this.teams,
    required this.githubUsername,
    this.userId = '',
  });

  @override
  ConsumerState<WorkspaceHubTasksTab> createState() =>
      _WorkspaceHubTasksTabState();
}

class _WorkspaceHubTasksTabState extends ConsumerState<WorkspaceHubTasksTab> {
  int? _teamFilterId;

  WorkspaceHubContext get _ctx => WorkspaceHubContext(
    workspaceId: widget.workspace.id,
    teams: widget.teams,
  );

  List<TeamEntity> get _creatableTeams => widget.teams
      .where(
        (team) => AccessControl.canManageTeam(
          workspace: widget.workspace,
          team: team,
          githubId: widget.userId,
          githubUsername: widget.githubUsername,
        ),
      )
      .toList();

  Future<void> _openCreateTask(List<TeamEntity> teams) async {
    final team = await TeamPickerSheet.show(
      context,
      teams: teams,
      title: 'Create task in',
    );
    if (team == null || !mounted) return;
    CustomBottomSheet.show(
      context: context,
      child: CreateTaskBottomSheet(team: team),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(workspaceAggregatedTasksProvider(_ctx));
    final anyLoading = widget.teams.any((team) {
      final key = teamTasksKey(
        workspaceId: widget.workspace.id,
        teamId: team.id.toString(),
      );
      return ref.watch(tasksProvider(key)).isLoading;
    });

    if (anyLoading && tasks.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final creatable = _creatableTeams;
    final body = _buildBody(tasks, hasFab: creatable.isNotEmpty);
    if (creatable.isEmpty) return body;

    return Stack(
      children: [
        Positioned.fill(child: body),
        Positioned(
          right: AppSpacing.md,
          bottom: AppSpacing.md + MediaQuery.paddingOf(context).bottom,
          child: FloatingActionButton(
            heroTag: null,
            tooltip: 'Create task',
            onPressed: () => _openCreateTask(creatable),
            backgroundColor: AppColors.primaryFillOf(context),
            foregroundColor: AppColors.onPrimaryFillOf(context),
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(List<TasksEntity> tasks, {required bool hasFab}) {
    if (tasks.isEmpty) {
      return const _HubEmptyState(
        icon: Icons.assignment_outlined,
        title: 'No tasks in this workspace',
        message:
            'Tasks from every team appear here once teams load their boards.',
      );
    }

    final groups = WorkspaceTaskGroups.from(tasks, teamId: _teamFilterId);
    final teamById = {for (final t in widget.teams) t.id: t};
    final filter = _TeamFilterMenu(
      teams: widget.teams,
      selectedTeamId: _teamFilterId,
      onSelected: (teamId) => setState(() => _teamFilterId = teamId),
    );

    Widget tile(TasksEntity task) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TaskListTile(
        key: ValueKey('${task.teamId}|${task.id}'),
        task: task,
        teamLabel: teamById[task.teamId]?.name,
        showStatus: task.isFinished,
        onTap: () {
          final team = teamById[task.teamId];
          if (team == null) return;
          context.openTaskDetail(
            task: task,
            team: team,
            githubUsername: widget.githubUsername,
          );
        },
      ),
    );

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        fabListBottomPadding(context, hasFab: hasFab),
      ),
      children: [
        Align(alignment: Alignment.centerRight, child: filter),
        if (groups.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xl),
            child: _HubEmptyState(
              icon: Icons.groups_outlined,
              title: 'No tasks for this team',
              message: 'Choose another team, or All teams, to see more tasks.',
            ),
          ),
        if (groups.overdue.isNotEmpty) ...[
          _SectionHeader(
            icon: Icons.schedule_rounded,
            title: 'Overdue',
            count: groups.overdue.length,
            accent: AppColors.taskOverdueOf(context),
            countBackground: AppColors.taskOverdueContainerOf(context),
          ),
          ...groups.overdue.map(tile),
        ],
        if (groups.upcoming.isNotEmpty) ...[
          if (groups.overdue.isNotEmpty) const SizedBox(height: AppSpacing.sm),
          _SectionHeader(
            icon: Icons.calendar_today_outlined,
            title: 'Upcoming',
            count: groups.upcoming.length,
            accent: AppColors.accentOf(context),
            countBackground: AppColors.primaryFixedOf(context),
          ),
          ...groups.upcoming.map(tile),
        ],
        if (groups.completed.isNotEmpty) ...[
          if (groups.overdue.isNotEmpty || groups.upcoming.isNotEmpty)
            const SizedBox(height: AppSpacing.sm),
          _SectionHeader(
            icon: Icons.task_alt_rounded,
            title: 'Completed',
            count: groups.completed.length,
            accent: AppColors.successOf(context),
            countBackground: AppColors.successContainerOf(context),
          ),
          ...groups.completed.map(tile),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final int count;
  final Color accent;
  final Color countBackground;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.count,
    required this.accent,
    required this.countBackground,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: SizedBox(
        height: 40,
        child: Row(
          children: [
            Icon(icon, size: 22, color: accent),
            const SizedBox(width: 10),
            Text(
              title,
              style: AppTextStyles.bodyMedium.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.headingOf(context),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Container(
              constraints: const BoxConstraints(minWidth: 24),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: countBackground,
                borderRadius: AppRadius.fullBorderRadius,
              ),
              child: Text(
                '$count',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamFilterMenu extends StatelessWidget {
  final List<TeamEntity> teams;
  final int? selectedTeamId;
  final ValueChanged<int?> onSelected;

  const _TeamFilterMenu({
    required this.teams,
    required this.selectedTeamId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final selectedName = selectedTeamId == null
        ? 'All teams'
        : teams
              .where((team) => team.id == selectedTeamId)
              .map((team) => team.name)
              .followedBy(const ['All teams'])
              .first;

    return PopupMenuButton<int>(
      tooltip: 'Filter tasks by team',
      onSelected: (teamId) => onSelected(teamId < 0 ? null : teamId),
      itemBuilder: (context) => [
        const PopupMenuItem(value: -1, child: Text('All teams')),
        for (final team in teams)
          PopupMenuItem(value: team.id, child: Text(team.name)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              selectedName,
              style: AppTextStyles.bodyCompactMedium.copyWith(
                color: AppColors.mutedOf(context),
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 20,
              color: AppColors.mutedOf(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _HubEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _HubEmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(
              title,
              style: AppTextStyles.title.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTextStyles.caption.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
