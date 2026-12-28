import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/domain/usecases/workspace_usecases.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';

part 'workspace_action_event.dart';
part 'workspace_action_state.dart';

class WorkspaceActionBloc
    extends Bloc<WorkspaceActionEvent, WorkspaceActionState> {
  final CreateWorkspaceUsecase _createWorkspaceUseCase;
  final DeleteWorkspaceUseCase _deleteWorkspaceUseCase;
  final UpdateWorkspaceUseCase _editWorkspaceUseCase;
  final LeaveWorkspaceUseCase _leaveWorkspaceUseCase;
  final List<WorkspaceEntity> _currentWorkspaces = [];

  WorkspaceActionBloc({
    required this._createWorkspaceUseCase,
    required this._deleteWorkspaceUseCase,
    required this._editWorkspaceUseCase,
    required this._leaveWorkspaceUseCase,
  }) : super(WorkspaceActionInitial()) {
    on<CreateWorkspaceEvent>((event, emit) async {
      try {
        final response = await _createWorkspaceUseCase.call(event.params);
        response.fold(
          (error) => emit(WorkspaceActionFailure(failureMessage(error))),
          (workspace) => emit(WorkspaceCreated(workspace, _currentWorkspaces)),
        );
      } on Failure catch (error) {
        emit(WorkspaceActionFailure(failureMessage(error)));
      } catch (e) {
        emit(WorkspaceActionFailure(failureMessage(e)));
      }
    });
    on<DeleteWorkspaceEvent>((event, emit) async {
      emit(WorkspaceDeletingState());
      try {
        final response = await _deleteWorkspaceUseCase.call(event.workspace);
        response.fold(
          (failure) => emit(WorkspaceActionFailure(failureMessage(failure))),
          (success) => success
              ? emit(WorkspaceDeletedState())
              : emit(WorkspaceActionFailure('Failed to delete the workspace')),
        );
      } on Failure catch (error) {
        emit(WorkspaceActionFailure(failureMessage(error)));
      } catch (e) {
        emit(WorkspaceActionFailure(failureMessage(e)));
      }
    });
    on<ModifyWorkspaceEvent>((event, emit) async {
      emit(WorkspaceEditingState());
      try {
        final response = await _editWorkspaceUseCase.call(event.params);
        response.fold(
          (failure) => emit(WorkspaceActionFailure(failureMessage(failure))),
          (modifiedWorkspace) => emit(WorkspaceEditedState()),
        );
      } catch (e) {
        emit(WorkspaceActionFailure(failureMessage(e)));
      }
    });
    on<LeaveFromTheWorkspaceEvent>((event, emit) async {
      emit(WorkspaceActionLoading());
      final params = WorkspaceParams(
        id: event.workspaceId,
        adminId: event.userId,
        repositoryName: event.repoName,
        githubOrgLogin: event.gitHubUsername,
      );
      final result = await _leaveWorkspaceUseCase.call(params);
      result.fold(
        (failure) => emit(WorkspaceActionFailure(failureMessage(failure))),
        (_) => emit(LeftFromTheWorkspaceState()),
      );
    });
  }
}
