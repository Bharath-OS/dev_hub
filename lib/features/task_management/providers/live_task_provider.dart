import 'package:dev_hub/features/task_management/data/datasource/issue_remote_datasource.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final issueRemoteDatasourceProvider = Provider<IssueRemoteDatasource>(
  (ref) => throw UnimplementedError('issueRemoteDatasourceProvider not overridden'),
);

class LiveTaskKey {
  final String workspaceId;
  final String teamId;
  final String taskId;

  const LiveTaskKey({
    required this.workspaceId,
    required this.teamId,
    required this.taskId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LiveTaskKey &&
          workspaceId == other.workspaceId &&
          teamId == other.teamId &&
          taskId == other.taskId;

  @override
  int get hashCode => Object.hash(workspaceId, teamId, taskId);
}

final liveTaskProvider = StreamProvider.family<TasksEntity?, LiveTaskKey>((
  ref,
  key,
) {
  final ds = ref.watch(issueRemoteDatasourceProvider);
  return ds
      .watchIssue(
        workspaceId: key.workspaceId,
        teamId: key.teamId,
        issueId: key.taskId,
      )
      .map((model) => model?.toEntity());
});