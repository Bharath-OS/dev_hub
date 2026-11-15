import 'package:dev_hub/features/task_management/data/datasource/task_activity_datasource.dart';
import 'package:dev_hub/features/task_management/domain/entity/task_activity_entity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final taskActivityDatasourceProvider = Provider<TaskActivityDatasource>(
  (ref) =>
      throw UnimplementedError('taskActivityDatasourceProvider not overridden'),
);

class TaskActivityKey {
  final String workspaceId;
  final String teamId;
  final String issueId;

  const TaskActivityKey({
    required this.workspaceId,
    required this.teamId,
    required this.issueId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskActivityKey &&
          workspaceId == other.workspaceId &&
          teamId == other.teamId &&
          issueId == other.issueId;

  @override
  int get hashCode => Object.hash(workspaceId, teamId, issueId);
}

final taskActivitiesProvider = StreamProvider.family<List<TaskActivityEntity>,
    TaskActivityKey>((ref, key) {
  final ds = ref.watch(taskActivityDatasourceProvider);
  return ds
      .watchActivities(
        workspaceId: key.workspaceId,
        teamId: key.teamId,
        issueId: key.issueId,
      )
      .map((list) => list.map((m) => m.toEntity()).toList());
});
