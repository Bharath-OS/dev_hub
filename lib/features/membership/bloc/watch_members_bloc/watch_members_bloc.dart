import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/domain/usecases/get_workspace_members_usecase.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'watch_members_event.dart';
part 'watch_members_state.dart';

class WatchMembersBloc extends Bloc<WatchMembersEvent, WatchMembersState> {
  final GetWorkspaceMembersUseCase _getWorkspaceMembersUseCase;

  WatchMembersBloc(this._getWorkspaceMembersUseCase)
    : super(WatchMembersInitial()) {
    on<WatchAllMembersEvent>((event, emit) async {
      emit(MembersLoadingState());
      final result = await _getWorkspaceMembersUseCase.call(event.workspaceId);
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
          onData: (members) => MembersLoaded(members),
          onError: (error, _) => WatchMembersFailure(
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
