import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/task_management/domain/entity/task_activity_entity.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_hub_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class WorkspaceHubActivityTab extends ConsumerWidget {
  final String workspaceId;
  final List<TeamEntity> teams;

  const WorkspaceHubActivityTab({
    super.key,
    required this.workspaceId,
    required this.teams,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctx = WorkspaceHubContext(workspaceId: workspaceId, teams: teams);
    final async = ref.watch(workspaceRecentActivityProvider(ctx));
    final dateFormat = DateFormat.MMMd().add_jm();

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _ActivityMessage(
        icon: Icons.error_outline_rounded,
        title: 'Couldn’t load activity',
        message: failureMessage(
          error,
          fallback: 'Could not load activity. Please try again.',
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const _ActivityMessage(
            icon: Icons.history_rounded,
            title: 'No recent activity',
            message:
                'Status changes and task updates from all teams will show up here.',
          );
        }

        return ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, index) {
            final item = items[index];
            return _ActivityTile(item: item, dateFormat: dateFormat);
          },
        );
      },
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final WorkspaceActivityItem item;
  final DateFormat dateFormat;

  const _ActivityTile({required this.item, required this.dateFormat});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activity = item.activity;

    return Semantics(
      label:
          '${item.teamName}, task ${item.taskTitle}, ${activity.actorLogin} ${activity.message}',
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: AppRadius.mdBorderRadius,
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.secondaryContainer,
              child: Icon(
                _iconFor(activity.type),
                size: 18,
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.taskTitle,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${activity.actorLogin} ${activity.message}',
                    style: AppTextStyles.body.copyWith(
                      fontSize: 13,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.teamName} · ${dateFormat.format(activity.createdAt)}',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11,
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(TaskActivityType type) {
    return switch (type) {
      TaskActivityType.statusChanged ||
      TaskActivityType.completed => Icons.swap_horiz_rounded,
      TaskActivityType.created => Icons.add_task_rounded,
      TaskActivityType.prOpened ||
      TaskActivityType.prMerged ||
      TaskActivityType.prClosed ||
      TaskActivityType.prApproved => Icons.merge_type_rounded,
      TaskActivityType.assigneeChanged => Icons.person_outline_rounded,
      TaskActivityType.deleted => Icons.delete_outline_rounded,
      TaskActivityType.updated => Icons.edit_outlined,
    };
  }
}

class _ActivityMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _ActivityMessage({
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
