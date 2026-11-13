import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/utils/api_response_validator.dart';
import 'package:dev_hub/features/milestone/domain/repository/milestone_repository.dart';
import 'package:dev_hub/features/milestone/params/milestone_params.dart';
import 'package:dev_hub/features/task_management/data/datasource/issue_github_datasource.dart';
import 'package:dev_hub/features/task_management/data/datasource/issue_remote_datasource.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/domain/repository/issue_repository.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:fpdart/fpdart.dart';

class IssueRepositoryImpl implements IssueRepository {
  final IssueRemoteDatasource issueRemoteDatasource;
  final IssueGithubDatasource issueGithubDatasource;
  final MilestoneRepository? milestoneRepository;

  IssueRepositoryImpl({
    required this.issueRemoteDatasource,
    required this.issueGithubDatasource,
    this.milestoneRepository,
  });

  bool _isClosed(String? state) => state == 'closed';

  Future<void> _adjustMilestone({
    required String workspaceId,
    required String? milestoneId,
    required int openDelta,
    required int closedDelta,
  }) async {
    final repo = milestoneRepository;
    if (repo == null ||
        milestoneId == null ||
        milestoneId.isEmpty ||
        (openDelta == 0 && closedDelta == 0)) {
      return;
    }
    await repo.adjustMilestoneCounts(
      AdjustMilestoneCountsParams(
        workspaceId: workspaceId,
        milestoneId: milestoneId,
        openDelta: openDelta,
        closedDelta: closedDelta,
      ),
    );
  }

  /// Moves an issue between milestones / open-closed buckets.
  Future<void> _syncMilestoneCounters({
    required String workspaceId,
    required String? oldMilestoneId,
    required bool oldClosed,
    required String? newMilestoneId,
    required bool newClosed,
  }) async {
    final oldId =
        (oldMilestoneId == null || oldMilestoneId.isEmpty) ? null : oldMilestoneId;
    final newId =
        (newMilestoneId == null || newMilestoneId.isEmpty) ? null : newMilestoneId;

    if (oldId == newId) {
      if (oldId == null || oldClosed == newClosed) return;
      if (!oldClosed && newClosed) {
        await _adjustMilestone(
          workspaceId: workspaceId,
          milestoneId: oldId,
          openDelta: -1,
          closedDelta: 1,
        );
      } else if (oldClosed && !newClosed) {
        await _adjustMilestone(
          workspaceId: workspaceId,
          milestoneId: oldId,
          openDelta: 1,
          closedDelta: -1,
        );
      }
      return;
    }

    if (oldId != null) {
      await _adjustMilestone(
        workspaceId: workspaceId,
        milestoneId: oldId,
        openDelta: oldClosed ? 0 : -1,
        closedDelta: oldClosed ? -1 : 0,
      );
    }
    if (newId != null) {
      await _adjustMilestone(
        workspaceId: workspaceId,
        milestoneId: newId,
        openDelta: newClosed ? 0 : 1,
        closedDelta: newClosed ? 1 : 0,
      );
    }
  }

  @override
  Future<Either<Failure, IssueModel>> createIssue(
    CreateIssueParams params,
  ) async {
    try {
      final response = await issueGithubDatasource.createIssue(params);
      final validated = ApiResponseValidator.validate(response);
      return await validated.fold(
        (failure) async => left(failure),
        (apiResponse) async {
          final data = apiResponse.data as Map<String, dynamic>;
          final issue = IssueModel.fromGitHub(
            json: data,
            workspaceId: params.workspaceId,
            teamId: params.teamId,
            milestone: params.milestone,
            milestoneId: params.milestoneId,
            priority: params.priority,
          );
          final saved = await issueRemoteDatasource.createIssue(
            workspaceId: params.workspaceId,
            teamId: params.teamId,
            issue: issue,
          );
          await _syncMilestoneCounters(
            workspaceId: params.workspaceId,
            oldMilestoneId: null,
            oldClosed: false,
            newMilestoneId: params.milestoneId,
            newClosed: _isClosed(saved.state),
          );
          return right(saved);
        },
      );
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, IssueModel>> updateIssue(
    UpdateIssueParams params,
  ) async {
    try {
      IssueModel? before;
      try {
        before = await issueRemoteDatasource.getIssue(
          workspaceId: params.workspaceId,
          teamId: params.teamId,
          issueId: params.issueId,
        );
      } catch (_) {
        before = null;
      }

      final response = await issueGithubDatasource.updateIssue(params);
      final validated = ApiResponseValidator.validate(response);
      return await validated.fold(
        (failure) async => left(failure),
        (apiResponse) async {
          final data = apiResponse.data as Map<String, dynamic>;
          final firestoreData = <String, dynamic>{
            if (params.title != null) 'title': params.title,
            if (params.description != null) 'description': params.description,
            if (params.assignees != null) ...{
              'assignee':
                  params.assignees!.isNotEmpty ? params.assignees!.first : '',
              'assignees': params.assignees,
            },
            if (params.clearMilestone) ...{
              'milestone': null,
              'milestoneId': null,
            } else ...{
              if (params.milestone != null) 'milestone': params.milestone,
              if (params.milestoneId != null) 'milestoneId': params.milestoneId,
            },
            if (params.priority != null) 'priority': params.priority,
            if (params.state != null) 'state': params.state,
            'html_url': data['html_url'],
            'updated_at':
                data['updated_at'] ?? DateTime.now().toIso8601String(),
          };
          final updated = await issueRemoteDatasource.updateIssue(
            workspaceId: params.workspaceId,
            teamId: params.teamId,
            issueId: params.issueId,
            data: firestoreData,
          );

          final oldMilestoneId = before?.milestoneId;
          final oldClosed = _isClosed(before?.state);
          final newMilestoneId = params.clearMilestone
              ? null
              : (params.milestoneId ?? before?.milestoneId);
          final newClosed = _isClosed(params.state ?? updated.state);

          await _syncMilestoneCounters(
            workspaceId: params.workspaceId,
            oldMilestoneId: oldMilestoneId,
            oldClosed: oldClosed,
            newMilestoneId: newMilestoneId,
            newClosed: newClosed,
          );

          return right(updated);
        },
      );
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteIssue(DeleteIssueParams params) async {
    try {
      IssueModel? before;
      try {
        before = await issueRemoteDatasource.getIssue(
          workspaceId: params.workspaceId,
          teamId: params.teamId,
          issueId: params.issueId,
        );
      } catch (_) {
        before = null;
      }

      // GitHub cannot delete issues — close as not planned, then drop Firestore.
      final closeResponse = await issueGithubDatasource.updateIssue(
        UpdateIssueParams(
          issueId: params.issueId,
          owner: params.owner,
          repo: params.repo,
          workspaceId: params.workspaceId,
          teamId: params.teamId,
          state: 'closed',
          stateReason: 'not_planned',
        ),
      );
      final validated = ApiResponseValidator.validate(closeResponse);
      return await validated.fold(
        (failure) async => left(failure),
        (_) async {
          await issueRemoteDatasource.deleteIssue(
            workspaceId: params.workspaceId,
            teamId: params.teamId,
            issueId: params.issueId,
          );
          if (before != null) {
            await _syncMilestoneCounters(
              workspaceId: params.workspaceId,
              oldMilestoneId: before.milestoneId,
              oldClosed: _isClosed(before.state),
              newMilestoneId: null,
              newClosed: false,
            );
          }
          return right(null);
        },
      );
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, IssueModel>> getIssue(GetIssueParams params) async {
    try {
      final issue = await issueRemoteDatasource.getIssue(
        workspaceId: params.workspaceId,
        teamId: params.teamId,
        issueId: params.issueId,
      );
      return right(issue);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, List<IssueModel>>> getAllIssues(
    GetAllIssuesParams params,
  ) async {
    try {
      final issues = await issueRemoteDatasource.getAllIssues(
        workspaceId: params.workspaceId,
        teamId: params.teamId,
      );
      return right(issues);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }
}
