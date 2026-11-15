import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/usecases/issue_usecases.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final getAssignedIssuesUseCaseProvider = Provider<GetAssignedIssuesUseCase>(
  (ref) =>
      throw UnimplementedError('getAssignedIssuesUseCaseProvider not overridden'),
);

class MyTasksState {
  final List<TasksEntity> tasks;
  final bool isLoading;
  final String? error;

  const MyTasksState({
    this.tasks = const [],
    this.isLoading = false,
    this.error,
  });

  MyTasksState copyWith({
    List<TasksEntity>? tasks,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return MyTasksState(
      tasks: tasks ?? this.tasks,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final myTasksProvider = NotifierProvider<MyTasksNotifier, MyTasksState>(
  MyTasksNotifier.new,
);

class MyTasksNotifier extends Notifier<MyTasksState> {
  @override
  MyTasksState build() => const MyTasksState();

  Future<void> load({required String githubUsername}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await ref.read(getAssignedIssuesUseCaseProvider).call(
          GetAssignedIssuesParams(githubUsername: githubUsername),
        );
    result.fold(
      (failure) => state = state.copyWith(
        isLoading: false,
        error: failure.message,
      ),
      (issues) => state = state.copyWith(
        isLoading: false,
        tasks: issues.map((e) => e.toEntity()).toList(),
        clearError: true,
      ),
    );
  }
}
