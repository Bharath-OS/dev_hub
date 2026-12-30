import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/domain/usecases/get_workspace_members_usecase.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'watch_members_event.dart';
part 'watch_members_state.dart';

class WatchMembersBloc extends Bloc<WatchMembersEvent, WatchMembersState> {
  final GetWorkspaceMembersUseCase _getWorkspaceMembersUseCase;
  int _generation = 0;

  WatchMembersBloc(this._getWorkspaceMembersUseCase)
    : super(WatchMembersInitial()) {
    on<WatchAllMembersEvent>((event, emit) async {
      // Handlers run concurrently, so only the latest request may emit.
      final generation = ++_generation;
      bool stale() => generation != _generation;
      final workspaceId = event.workspaceId;
      emit(MembersLoadingState(workspaceId: workspaceId));
      final result = await _getWorkspaceMembersUseCase.call(workspaceId);
      if (stale()) return;
      await result.fold((failure) async {
        emit(
          WatchMembersFailure(
            failureMessage(
              failure,
              fallback: 'Could not load members. Please try again.',
            ),
          ),
        );
      }, (stream) async {
        await emit.forEach<List<MemberEntity>>(
          stream,
          onData: (members) => stale()
              ? state
              : MembersLoaded(members, workspaceId: workspaceId),
          onError: (error, _) => stale()
              ? state
              : WatchMembersFailure(
                  failureMessage(
                    error,
                    fallback: 'Could not load members. Please try again.',
                  ),
                ),
        );
      });
    });
  }
}
