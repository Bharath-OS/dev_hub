import 'package:dev_hub/features/task_management/domain/entity/task_activity_entity.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/providers/task_activity_provider.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_announcement_entity.dart';
import 'package:dev_hub/features/workspace/domain/usecases/workspace_announcement_usecases.dart';
import 'package:dev_hub/features/workspace/domain/workspace_task_progress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final watchWorkspaceAnnouncementsUseCaseProvider =
    Provider<WatchWorkspaceAnnouncementsUseCase>(
  (ref) => throw UnimplementedError(
    'watchWorkspaceAnnouncementsUseCaseProvider not overridden',
  ),
);

final createWorkspaceAnnouncementUseCaseProvider =
    Provider<CreateWorkspaceAnnouncementUseCase>(
  (ref) => throw UnimplementedError(
    'createWorkspaceAnnouncementUseCaseProvider not overridden',
  ),
);

final workspaceAnnouncementsProvider = StreamProvider.autoDispose
    .family<List<WorkspaceAnnouncementEntity>, String>((ref, workspaceId) {
  final useCase = ref.watch(watchWorkspaceAnnouncementsUseCaseProvider);
  return useCase(workspaceId);
});

class WorkspaceHubContext {
  final String workspaceId;
  final List<TeamEntity> teams;

  const WorkspaceHubContext({
    required this.workspaceId,
    required this.teams,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WorkspaceHubContext &&
          workspaceId == other.workspaceId &&
          _listEq(teams, other.teams);

  @override
  int get hashCode => Object.hash(workspaceId, Object.hashAll(teams.map((t) => t.id)));

  static bool _listEq(List<TeamEntity> a, List<TeamEntity> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }
}

/// All tasks currently loaded for each team in the hub context.
final workspaceAggregatedTasksProvider = Provider.autoDispose
    .family<List<TasksEntity>, WorkspaceHubContext>((ref, ctx) {
  final merged = <TasksEntity>[];
  for (final team in ctx.teams) {
    final key = teamTasksKey(
      workspaceId: ctx.workspaceId,
      teamId: team.id.toString(),
    );
    merged.addAll(ref.watch(tasksProvider(key)).tasks);
  }
  return merged;
});

final workspaceTaskProgressProvider = Provider.autoDispose
    .family<WorkspaceTaskProgress, WorkspaceHubContext>((ref, ctx) {
  final tasks = ref.watch(workspaceAggregatedTasksProvider(ctx));
  return WorkspaceTaskProgressCalculator.fromTasks(tasks);
});

class WorkspaceActivityItem {
  final TaskActivityEntity activity;
  final String taskId;
  final String taskTitle;
  final String teamId;
  final String teamName;

  const WorkspaceActivityItem({
    required this.activity,
    required this.taskId,
    required this.taskTitle,
    required this.teamId,
    required this.teamName,
  });
}

/// Recent task activities across the workspace (best-effort, capped).
final workspaceRecentActivityProvider = FutureProvider.autoDispose
    .family<List<WorkspaceActivityItem>, WorkspaceHubContext>((ref, ctx) async {
  final ds = ref.watch(taskActivityDatasourceProvider);
  final tasks = ref.watch(workspaceAggregatedTasksProvider(ctx));
  if (tasks.isEmpty) return const [];

  final sorted = [...tasks]
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final capped = sorted.take(12).toList();
  final teamById = {for (final t in ctx.teams) t.id.toString(): t};

  final items = <WorkspaceActivityItem>[];
  for (final task in capped) {
    final teamId = task.teamId.toString();
    final team = teamById[teamId];
    final activities = await ds.fetchRecentActivities(
      workspaceId: ctx.workspaceId,
      teamId: teamId,
      issueId: task.id,
      limit: 3,
    );
    for (final model in activities) {
      final entity = model.toEntity();
      items.add(
        WorkspaceActivityItem(
          activity: entity,
          taskId: task.id,
          taskTitle: task.title,
          teamId: teamId,
          teamName: team?.name ?? 'Team',
        ),
      );
    }
  }

  items.sort(
    (a, b) => b.activity.createdAt.compareTo(a.activity.createdAt),
  );
  return items.take(40).toList(growable: false);
});