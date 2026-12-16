import 'package:dev_hub/features/task_management/data/datasource/task_activity_datasource.dart';
import 'package:dev_hub/features/task_management/data/models/task_activity_model.dart';
import 'package:dev_hub/features/task_management/domain/usecases/issue_usecases.dart';
import 'package:dev_hub/features/task_management/domain/usecases/transition_task_status_usecase.dart';
import 'package:dev_hub/features/task_management/providers/task_activity_provider.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'fake_issue_repository.dart';

Iterable taskTestOverrides(FakeIssueRepository repo) sync* {
  final transition = TransitionTaskStatusUseCase(repo);
  final getAll = GetAllIssuesUseCase(repo);
  final getOne = GetIssueUseCase(repo);

  yield* [
    transitionTaskStatusUseCaseProvider.overrideWithValue(transition),
    getAllIssuesUseCaseProvider.overrideWithValue(getAll),
    getIssueUseCaseProvider.overrideWithValue(getOne),
    updateIssueUseCaseProvider.overrideWithValue(UpdateIssueUseCase(repo)),
    createIssueUseCaseProvider.overrideWithValue(CreateIssueUseCase(repo)),
    deleteIssueUseCaseProvider.overrideWithValue(DeleteIssueUseCase(repo)),
    taskActivityDatasourceProvider.overrideWithValue(
      _NoopTaskActivityDatasource(),
    ),
  ];
}

class _NoopTaskActivityDatasource implements TaskActivityDatasource {
  @override
  Future<void> addActivity({
    required String workspaceId,
    required String teamId,
    required String issueId,
    required TaskActivityModel activity,
  }) async {}

  @override
  Future<List<TaskActivityModel>> fetchRecentActivities({
    required String workspaceId,
    required String teamId,
    required String issueId,
    int limit = 20,
  }) async =>
      const [];

  @override
  Stream<List<TaskActivityModel>> watchActivities({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) =>
      const Stream.empty();
}