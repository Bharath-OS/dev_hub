import 'package:dev_hub/features/task_management/data/datasource/issue_remote_datasource.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeIssueRemoteDatasource implements IssueRemoteDatasource {
  final Stream<IssueModel?> stream;

  _FakeIssueRemoteDatasource(this.stream);

  @override
  String newTaskId({required String workspaceId, required String teamId}) =>
      'local-task';

  @override
  Stream<IssueModel?> watchIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) =>
      stream;

  @override
  Future<IssueModel> createIssue({
    required String workspaceId,
    required String teamId,
    required IssueModel issue,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> deleteIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) =>
      throw UnimplementedError();

  @override
  Future<List<IssueModel>> getAllIssues({
    required String workspaceId,
    required String teamId,
  }) =>
      throw UnimplementedError();

  @override
  Future<List<IssueModel>> getAssignedIssues({
    required String githubUsername,
  }) =>
      throw UnimplementedError();

  @override
  Future<IssueModel> getIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) =>
      throw UnimplementedError();

  @override
  Future<IssueModel> updateIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
    required Map<String, dynamic> data,
  }) =>
      throw UnimplementedError();
}

void main() {
  test('liveTaskProvider maps streamed Firestore issue to entity', () async {
    final model = IssueModel.fromFirestore({
      'issueId': '42',
      'title': 'Live',
      'description': '',
      'workspace_id': 'ws',
      'team_id': '1',
      'state': 'in_review',
      'created_at': DateTime(2024).toIso8601String(),
      'updated_at': DateTime(2024).toIso8601String(),
    });

    final ds = _FakeIssueRemoteDatasource(Stream.value(model));
    final entity = await ds
        .watchIssue(workspaceId: 'ws', teamId: '1', issueId: '42')
        .map((issue) => issue!.toEntity())
        .first;

    expect(entity.status, TaskStatus.inProgress);
    expect(entity.title, 'Live');
  });
}