import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/task_detail_screen.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_list_tile.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/domain/workspace_task_progress.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_hub_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WorkspaceHubTasksTab extends ConsumerWidget {
  final WorkspaceEntity workspace;
  final List<TeamEntity> teams;
  final String githubUsername;

  const WorkspaceHubTasksTab({
    super.key,
    required this.workspace,
    required this.teams,
    required this.githubUsername,
  });

  WorkspaceHubContext get _ctx => WorkspaceHubContext(
        workspaceId: workspace.id,
        teams: teams,
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final progress = ref.watch(workspaceTaskProgressProvider(_ctx));
    final tasks = ref.watch(workspaceAggregatedTasksProvider(_ctx));
    final anyLoading = teams.any((team) {
      final key = teamTasksKey(
        workspaceId: workspace.id,
        teamId: team.id.toString(),
      );
      return ref.watch(tasksProvider(key)).isLoading;
    });
    final teamById = {for (final t in teams) t.id: t};

    if (anyLoading && tasks.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (tasks.isEmpty) {
      return _HubEmptyState(
        icon: Icons.assignment_outlined,
        title: 'No tasks in this workspace',
        message:
            'Tasks from every team appear here once teams load their boards.',
      );
    }

    final sorted = [...tasks]
      ..sort((a, b) {
        final statusOrder = _statusRank(a.status).compareTo(_statusRank(b.status));
        if (statusOrder != 0) return statusOrder;
        return b.createdAt.compareTo(a.createdAt);
      });

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      children: [
        _ProgressSummaryChip(progress: progress),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${tasks.length} tasks across ${teams.length} teams',
          style: AppTextStyles.caption.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var i = 0; i < sorted.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: TaskListTile(
              task: sorted[i],
              onTap: () {
                final team = teamById[sorted[i].teamId];
                if (team == null) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TaskDetailScreen(
                      task: sorted[i],
                      team: team,
                      githubUsername: githubUsername,
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  int _statusRank(TaskStatus status) {
    return switch (status) {
      TaskStatus.inReview => 0,
      TaskStatus.inProgress => 1,
      TaskStatus.todo => 2,
      TaskStatus.done => 3,
    };
  }
}

class _ProgressSummaryChip extends StatelessWidget {
  final WorkspaceTaskProgress progress;

  const _ProgressSummaryChip({required this.progress});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      label: progress.hasTasks
          ? 'Workspace progress ${progress.percentDisplay} percent. ${progress.summaryLabel}'
          : 'No workspace tasks yet',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: AppRadius.mdBorderRadius,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    progress.hasTasks
                        ? '${progress.percentDisplay}% complete'
                        : 'Progress',
                    style: AppTextStyles.title.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    progress.summaryLabel,
                    style: AppTextStyles.caption.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 48,
              height: 48,
              child: CircularProgressIndicator(
                value: progress.hasTasks ? progress.ratio : 0,
                strokeWidth: 5,
                color: theme.colorScheme.primary,
                backgroundColor:
                    theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.2),
              ),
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