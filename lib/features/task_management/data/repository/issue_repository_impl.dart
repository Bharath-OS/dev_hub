import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/utils/api_response_validator.dart';
import 'package:dev_hub/features/chat/domain/entity/task_status_chat_details.dart';
import 'package:dev_hub/features/chat/domain/repository/chat_repository.dart';
import 'package:dev_hub/features/chat/domain/task_chat_visibility.dart';
import 'package:dev_hub/features/chat/params/chat_params.dart';
import 'package:dev_hub/features/milestone/domain/repository/milestone_repository.dart';
import 'package:dev_hub/features/milestone/params/milestone_params.dart';
import 'package:dev_hub/features/task_management/data/datasource/issue_github_datasource.dart';
import 'package:dev_hub/features/task_management/data/datasource/issue_remote_datasource.dart';
import 'package:dev_hub/features/task_management/data/datasource/task_activity_datasource.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/data/models/task_activity_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/task_activity_entity.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/repository/issue_repository.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:fpdart/fpdart.dart';

class IssueRepositoryImpl implements IssueRepository {
  final IssueRemoteDatasource issueRemoteDatasource;
  final IssueGithubDatasource issueGithubDatasource;
  final MilestoneRepository? milestoneRepository;
  final TaskActivityDatasource? activityDatasource;
  final ChatRepository? chatRepository;

  IssueRepositoryImpl({
    required this.issueRemoteDatasource,
    required this.issueGithubDatasource,
    this.milestoneRepository,
    this.activityDatasource,
    this.chatRepository,
  });

  bool _isClosed(String? state) =>
      TaskStatusWorkflow.isTerminalFirestoreState(state);

  bool _shouldCallGitHubForUpdate(
    UpdateIssueParams params,
    IssueModel? before,
  ) {
    if (before != null && !before.linkedToGitHub) return false;
    if (params.title != null ||
        params.description != null ||
        params.assignees != null) {
      return true;
    }
    if (params.milestone != null ||
        params.milestoneId != null ||
        params.clearMilestone) {
      return true;
    }
    if (params.priority != null ||
        params.dueDate != null ||
        params.clearDueDate) {
      return true;
    }
    if (params.state == null) return false;
    return TaskStatusWorkflow.shouldSyncStatusToGitHub(
      previousFirestoreState: before?.state,
      newFirestoreState: params.state!,
    );
  }

  Future<void> _postTaskStatusChatMessage({
    required UpdateIssueParams params,
    required TaskStatus from,
    required TaskStatus to,
    required IssueModel issue,
  }) async {
    final chat = chatRepository;
    if (chat == null) return;
    if (!TaskChatVisibility.showsStatusChange(
      from: from,
      to: to,
      linkedToGitHub: issue.linkedToGitHub,
    )) {
      return;
    }
    final senderId = (params.actorUid ?? '').trim();
    if (senderId.isEmpty) return;
    final actorName = (params.actorDisplayName?.trim().isNotEmpty ?? false)
        ? params.actorDisplayName!.trim()
        : (params.actorLogin ?? 'Someone');
    final taskTitle = issue.title;
    final text = TaskStatusWorkflow.teamChatStatusMessage(
      actorName: actorName,
      taskTitle: taskTitle,
      from: from,
      to: to,
    );
    try {
      await chat.sendTaskStatusChangedMessage(
        SendTaskStatusChangedMessageParams(
          workspaceId: params.workspaceId,
          teamId: params.teamId,
          senderId: senderId,
          senderName: actorName,
          text: text,
          taskId: params.issueId,
          taskTitle: taskTitle,
          taskStatus: TaskStatusChatDetails(
            fromStatus: TaskStatusWorkflow.firestoreStateFor(from),
            toStatus: TaskStatusWorkflow.firestoreStateFor(to),
          ),
        ),
      );
    } catch (_) {
      // Best-effort team chat activity.
    }
  }

  Future<void> _postTaskCreatedChatMessage({
    required CreateIssueParams params,
    required String issueId,
    required String title,
    required List<String> assignees,
  }) async {
    final chat = chatRepository;
    if (chat == null) return;
    final senderId = (params.actorUid ?? '').trim();
    final senderName = (params.actorDisplayName?.trim().isNotEmpty ?? false)
        ? params.actorDisplayName!.trim()
        : (params.actorLogin ?? 'Someone');
    if (senderId.isEmpty) return;
    try {
      await chat.sendTaskCreatedMessage(
        SendTaskCreatedMessageParams(
          workspaceId: params.workspaceId,
          teamId: params.teamId,
          senderId: senderId,
          senderName: senderName,
          senderAvatarUrl: params.actorAvatarUrl,
          taskId: issueId,
          taskTitle: title,
          assigneeLogins: assignees,
        ),
      );
    } catch (_) {
      // Chat card is best-effort; never fail task create.
    }
  }

  Future<void> _appendActivity({
    required String workspaceId,
    required String teamId,
    required String issueId,
    required TaskActivityType type,
    required String message,
    String? actorLogin,
    String? actorUid,
    Map<String, dynamic> metadata = const {},
  }) async {
    final ds = activityDatasource;
    if (ds == null) return;
    final login = (actorLogin ?? '').trim();
    try {
      await ds.addActivity(
        workspaceId: workspaceId,
        teamId: teamId,
        issueId: issueId,
        activity: TaskActivityModel(
          id: '',
          type: TaskActivityModel.typeName(type),
          message: message,
          actorLogin: login.isEmpty ? 'system' : login,
          actorUid: actorUid,
          metadata: metadata,
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
    } catch (_) {
      // Activity is best-effort; never fail the primary mutation.
    }
  }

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
    if (!params.createGitHubIssue) {
      return _createWorkspaceTask(params);
    }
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
            dueDate: params.dueDate,
            createdByLogin: params.actorLogin,
            createdByUid: params.actorUid,
            createdByDisplayName: params.actorDisplayName,
            owner: params.owner,
            repo: params.repo,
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
          await _appendActivity(
            workspaceId: params.workspaceId,
            teamId: params.teamId,
            issueId: saved.issueId,
            type: TaskActivityType.created,
            message: 'created this task',
            actorLogin: params.actorLogin,
            actorUid: params.actorUid,
          );
          await _postTaskCreatedChatMessage(
            params: params,
            issueId: saved.issueId,
            title: saved.title,
            assignees: saved.assignees,
          );
          return right(saved);
        },
      );
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  Future<Either<Failure, IssueModel>> _createWorkspaceTask(
    CreateIssueParams params,
  ) async {
    try {
      final now = DateTime.now().toIso8601String();
      final issue = IssueModel(
        issueId: issueRemoteDatasource.newTaskId(
          workspaceId: params.workspaceId,
          teamId: params.teamId,
        ),
        title: params.title,
        description: params.description,
        assignees: params.assignees,
        workspaceId: params.workspaceId,
        teamId: params.teamId,
        state: 'created',
        milestone: params.milestone,
        milestoneId: params.milestoneId,
        priority: params.priority,
        dueDate: params.dueDate,
        createdAt: now,
        updatedAt: now,
        createdByLogin: params.actorLogin,
        createdByUid: params.actorUid,
        createdByDisplayName: params.actorDisplayName,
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
        newClosed: false,
      );
      await _appendActivity(
        workspaceId: params.workspaceId,
        teamId: params.teamId,
        issueId: saved.issueId,
        type: TaskActivityType.created,
        message: 'created this task',
        actorLogin: params.actorLogin,
        actorUid: params.actorUid,
      );
      await _postTaskCreatedChatMessage(
        params: params,
        issueId: saved.issueId,
        title: saved.title,
        assignees: saved.assignees,
      );
      return right(saved);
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

      if (before != null &&
          (!before.linkedToGitHub ||
              !_shouldCallGitHubForUpdate(params, before))) {
        final statusChanged =
            params.state != null && params.state != before.state;
        final previousStatus = TaskStatusWorkflow.fromFirestoreState(
          before.state,
        );
        final nextStatus = params.state == null
            ? previousStatus
            : TaskStatusWorkflow.fromFirestoreState(params.state!);
        final firestoreData = <String, dynamic>{
          if (params.title != null) 'title': params.title,
          if (params.description != null) 'description': params.description,
          if (params.assignees != null) 'assignees': params.assignees,
          if (params.clearMilestone) ...{
            'milestone': null,
            'milestoneId': null,
          } else ...{
            if (params.milestone != null) 'milestone': params.milestone,
            if (params.milestoneId != null) 'milestoneId': params.milestoneId,
          },
          if (params.clearDueDate)
            'dueDate': null
          else if (params.dueDate != null)
            'dueDate': params.dueDate,
          if (params.priority != null) 'priority': params.priority,
          if (params.state != null) 'state': params.state,
          if (params.state != null &&
              _isClosed(before.state) &&
              !_isClosed(params.state))
            'closedViaPullRequest': false,
          'updated_at': DateTime.now().toIso8601String(),
          if ((params.actorUid ?? '').trim().isNotEmpty)
            'lastActorUid': params.actorUid!.trim(),
          if ((params.actorLogin ?? '').trim().isNotEmpty)
            'lastActorLogin': params.actorLogin!.trim(),
          if ((params.actorDisplayName ?? '').trim().isNotEmpty)
            'lastActorName': params.actorDisplayName!.trim(),
        };
        final updated = await issueRemoteDatasource.updateIssue(
          workspaceId: params.workspaceId,
          teamId: params.teamId,
          issueId: params.issueId,
          data: firestoreData,
        );
        if (!before.linkedToGitHub) {
          final newMilestoneId = params.clearMilestone
              ? null
              : (params.milestoneId ?? before.milestoneId);
          await _syncMilestoneCounters(
            workspaceId: params.workspaceId,
            oldMilestoneId: before.milestoneId,
            oldClosed: _isClosed(before.state),
            newMilestoneId: newMilestoneId,
            newClosed: _isClosed(params.state ?? updated.state),
          );
        }
        await _appendActivity(
          workspaceId: params.workspaceId,
          teamId: params.teamId,
          issueId: params.issueId,
          type: statusChanged
              ? TaskActivityType.statusChanged
              : TaskActivityType.updated,
          message: statusChanged
              ? TaskStatusWorkflow.activityMessage(
                  previousStatus,
                  nextStatus,
                )
              : 'updated this task',
          actorLogin: params.actorLogin,
          actorUid: params.actorUid,
          metadata: {
            if (statusChanged) 'fromStatus': previousStatus.name,
            if (statusChanged) 'toStatus': nextStatus.name,
            if (params.state != null) 'state': params.state,
          },
        );
        if (statusChanged) {
          await _postTaskStatusChatMessage(
            params: params,
            from: previousStatus,
            to: nextStatus,
            issue: updated,
          );
        }
        return right(updated);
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
            if (params.assignees != null) 'assignees': params.assignees,
            if (params.clearMilestone) ...{
              'milestone': null,
              'milestoneId': null,
            } else ...{
              if (params.milestone != null) 'milestone': params.milestone,
              if (params.milestoneId != null) 'milestoneId': params.milestoneId,
            },
            if (params.clearDueDate)
              'dueDate': null
            else if (params.dueDate != null)
              'dueDate': params.dueDate,
            if (params.priority != null) 'priority': params.priority,
            if (params.state != null) 'state': params.state,
            if (params.state != null &&
                _isClosed(before?.state) &&
                !_isClosed(params.state))
              'closedViaPullRequest': false,
            'html_url': data['html_url'],
            'updated_at':
                data['updated_at'] ?? DateTime.now().toIso8601String(),
            if ((params.actorUid ?? '').trim().isNotEmpty)
              'lastActorUid': params.actorUid!.trim(),
            if ((params.actorLogin ?? '').trim().isNotEmpty)
              'lastActorLogin': params.actorLogin!.trim(),
            if ((params.actorDisplayName ?? '').trim().isNotEmpty)
              'lastActorName': params.actorDisplayName!.trim(),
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

          final completed =
              params.state == 'closed' && params.stateReason == 'completed';
          final previousStatus = before == null
              ? TaskStatusWorkflow.fromFirestoreState(updated.state)
              : TaskStatusWorkflow.fromFirestoreState(before.state);
          final nextStatus = TaskStatusWorkflow.fromFirestoreState(
            params.state ?? updated.state,
          );
          final statusChanged =
              params.state != null && params.state != before?.state;
          await _appendActivity(
            workspaceId: params.workspaceId,
            teamId: params.teamId,
            issueId: params.issueId,
            type: completed
                ? TaskActivityType.completed
                : (statusChanged
                    ? TaskActivityType.statusChanged
                    : TaskActivityType.updated),
            message: completed
                ? 'marked this task as complete'
                : (statusChanged
                    ? TaskStatusWorkflow.activityMessage(
                        previousStatus,
                        nextStatus,
                      )
                    : 'updated this task'),
            actorLogin: params.actorLogin,
            actorUid: params.actorUid,
            metadata: {
              if (params.state != null) 'state': params.state,
              if (params.stateReason != null) 'stateReason': params.stateReason,
            },
          );
          if (statusChanged) {
            await _postTaskStatusChatMessage(
              params: params,
              from: previousStatus,
              to: nextStatus,
              issue: updated,
            );
          }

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

      if (before != null && !before.linkedToGitHub) {
        await _appendActivity(
          workspaceId: params.workspaceId,
          teamId: params.teamId,
          issueId: params.issueId,
          type: TaskActivityType.deleted,
          message: 'deleted this task',
          actorLogin: params.actorLogin,
          actorUid: params.actorUid,
        );
        await issueRemoteDatasource.deleteIssue(
          workspaceId: params.workspaceId,
          teamId: params.teamId,
          issueId: params.issueId,
        );
        await _syncMilestoneCounters(
          workspaceId: params.workspaceId,
          oldMilestoneId: before.milestoneId,
          oldClosed: _isClosed(before.state),
          newMilestoneId: null,
          newClosed: false,
        );
        return right(null);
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
          await _appendActivity(
            workspaceId: params.workspaceId,
            teamId: params.teamId,
            issueId: params.issueId,
            type: TaskActivityType.deleted,
            message: 'deleted this task',
            actorLogin: params.actorLogin,
            actorUid: params.actorUid,
          );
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

  @override
  Future<Either<Failure, List<IssueModel>>> getAssignedIssues(
    GetAssignedIssuesParams params,
  ) async {
    try {
      final issues = await issueRemoteDatasource.getAssignedIssues(
        githubUsername: params.githubUsername,
      );
      return right(issues);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }
}
