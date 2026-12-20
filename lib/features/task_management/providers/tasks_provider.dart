import 'package:dev_hub/features/milestone/providers/milestones_provider.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/usecases/issue_usecases.dart';
import 'package:dev_hub/features/task_management/domain/usecases/transition_task_status_usecase.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Override these in [ProviderScope] from `main.dart` with real use-case instances.
final createIssueUseCaseProvider = Provider<CreateIssueUseCase>(
  (ref) => throw UnimplementedError('createIssueUseCaseProvider not overridden'),
);

final updateIssueUseCaseProvider = Provider<UpdateIssueUseCase>(
  (ref) => throw UnimplementedError('updateIssueUseCaseProvider not overridden'),
);

final transitionTaskStatusUseCaseProvider = Provider<TransitionTaskStatusUseCase>(
  (ref) => throw UnimplementedError(
    'transitionTaskStatusUseCaseProvider not overridden',
  ),
);

final deleteIssueUseCaseProvider = Provider<DeleteIssueUseCase>(
  (ref) => throw UnimplementedError('deleteIssueUseCaseProvider not overridden'),
);

final getIssueUseCaseProvider = Provider<GetIssueUseCase>(
  (ref) => throw UnimplementedError('getIssueUseCaseProvider not overridden'),
);

final getAllIssuesUseCaseProvider = Provider<GetAllIssuesUseCase>(
  (ref) => throw UnimplementedError('getAllIssuesUseCaseProvider not overridden'),
);

/// Builds a stable family key for a team's task list.
String teamTasksKey({
  required String workspaceId,
  required String teamId,
}) => '$workspaceId|$teamId';

class TasksState {
  final List<TasksEntity> tasks;
  final bool isLoading;
  final bool isSubmitting;
  final String? error;

  const TasksState({
    this.tasks = const [],
    this.isLoading = false,
    this.isSubmitting = false,
    this.error,
  });

  TasksState copyWith({
    List<TasksEntity>? tasks,
    bool? isLoading,
    bool? isSubmitting,
    String? error,
    bool clearError = false,
  }) {
    return TasksState(
      tasks: tasks ?? this.tasks,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Per-team task counts keyed by [teamTasksKey]. Used to derive workspace totals.
final teamTaskCountsProvider =
    NotifierProvider<TeamTaskCountsNotifier, Map<String, int>>(
  TeamTaskCountsNotifier.new,
);

class TeamTaskCountsNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => {};

  void setCount(String teamKey, int count) {
    state = {...state, teamKey: count};
  }
}

/// Total tasks across every loaded team in a workspace.
final workspaceTaskCountProvider = Provider.family<int, String>((
  ref,
  workspaceId,
) {
  final counts = ref.watch(teamTaskCountsProvider);
  final prefix = '$workspaceId|';
  return counts.entries
      .where((entry) => entry.key.startsWith(prefix))
      .fold(0, (sum, entry) => sum + entry.value);
});

/// Per-team task list. Family argument is [teamTasksKey].
final tasksProvider =
    NotifierProvider.family<TasksNotifier, TasksState, String>(
  TasksNotifier.new,
);

class TasksNotifier extends Notifier<TasksState> {
  TasksNotifier(this.teamKey);

  final String teamKey;

  @override
  TasksState build() => const TasksState();

  (String workspaceId, String teamId) get _ids {
    final parts = teamKey.split('|');
    return (parts[0], parts.length > 1 ? parts[1] : '');
  }

  void _syncTeamCount() {
    ref.read(teamTaskCountsProvider.notifier).setCount(
          teamKey,
          state.tasks.length,
        );
  }

  Future<void> _refreshMilestones(String workspaceId) async {
    try {
      await ref.read(milestonesProvider(workspaceId).notifier).load();
    } catch (_) {
      // Milestone refresh is best-effort; task mutation already succeeded.
    }
  }

  Future<TasksEntity?> fetchTaskById({
    required String issueId,
    required String owner,
    required String repo,
  }) async {
    final (workspaceId, teamId) = _ids;
    final result = await ref.read(getIssueUseCaseProvider).call(
          GetIssueParams(
            issueId: issueId,
            owner: owner,
            repo: repo,
            workspaceId: workspaceId,
            teamId: teamId,
          ),
        );
    return result.fold(
      (_) => null,
      (issue) {
        final entity = issue.toEntity();
        final tasks = state.tasks;
        final exists = tasks.any((t) => t.id == entity.id);
        state = state.copyWith(
          tasks: exists
              ? [
                  for (final t in tasks) if (t.id == entity.id) entity else t,
                ]
              : [...tasks, entity],
        );
        _syncTeamCount();
        return entity;
      },
    );
  }

  Future<void> loadTasks({
    required String owner,
    required String repo,
  }) async {
    final (workspaceId, teamId) = _ids;
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await ref.read(getAllIssuesUseCaseProvider).call(
          GetAllIssuesParams(
            workspaceId: workspaceId,
            teamId: teamId,
            owner: owner,
            repo: repo,
          ),
        );
    result.fold(
      (failure) => state = state.copyWith(
        isLoading: false,
        error: failure.message,
      ),
      (issues) {
        state = state.copyWith(
          isLoading: false,
          tasks: issues.map((issue) => issue.toEntity()).toList(),
          clearError: true,
        );
        _syncTeamCount();
      },
    );
  }

  Future<bool> createTask(CreateIssueParams params) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    final result = await ref.read(createIssueUseCaseProvider).call(params);
    return await result.fold(
      (failure) async {
        state = state.copyWith(
          isSubmitting: false,
          error: failure.message,
        );
        return false;
      },
      (issue) async {
        final entity = issue.toEntity();
        state = state.copyWith(
          isSubmitting: false,
          tasks: [...state.tasks, entity],
          clearError: true,
        );
        _syncTeamCount();
        if (params.milestoneId != null && params.milestoneId!.isNotEmpty) {
          await _refreshMilestones(params.workspaceId);
        }
        return true;
      },
    );
  }

  Future<bool> transitionTaskStatus(TransitionTaskStatusParams params) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    final result =
        await ref.read(transitionTaskStatusUseCaseProvider).call(params);
    return await result.fold(
      (failure) async {
        state = state.copyWith(
          isSubmitting: false,
          error: failure.message,
        );
        return false;
      },
      (issue) async {
        final entity = issue.toEntity();
        state = state.copyWith(
          isSubmitting: false,
          tasks: [
            for (final task in state.tasks)
              if (task.id == entity.id) entity else task,
          ],
          clearError: true,
        );
        _syncTeamCount();
        await _refreshMilestones(params.workspaceId);
        return true;
      },
    );
  }

  Future<bool> updateTask(UpdateIssueParams params) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    final result = await ref.read(updateIssueUseCaseProvider).call(params);
    return await result.fold(
      (failure) async {
        state = state.copyWith(
          isSubmitting: false,
          error: failure.message,
        );
        return false;
      },
      (issue) async {
        final entity = issue.toEntity();
        state = state.copyWith(
          isSubmitting: false,
          tasks: [
            for (final task in state.tasks)
              if (task.id == entity.id) entity else task,
          ],
          clearError: true,
        );
        _syncTeamCount();
        await _refreshMilestones(params.workspaceId);
        return true;
      },
    );
  }

  Future<bool> deleteTask(DeleteIssueParams params) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    final result = await ref.read(deleteIssueUseCaseProvider).call(params);
    return await result.fold(
      (failure) async {
        state = state.copyWith(
          isSubmitting: false,
          error: failure.message,
        );
        return false;
      },
      (_) async {
        state = state.copyWith(
          isSubmitting: false,
          tasks: state.tasks.where((task) => task.id != params.issueId).toList(),
          clearError: true,
        );
        _syncTeamCount();
        await _refreshMilestones(params.workspaceId);
        return true;
      },
    );
  }
}
