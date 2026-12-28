import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/domain/usecases/get_team_members_usecase.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'watch_team_members_event.dart';
part 'watch_team_members_state.dart';

class WatchTeamMembersBloc
    extends Bloc<WatchTeamMembersEvent, WatchTeamMembersState> {
  final GetTeamMembersUseCase _getTeamMembersUseCase;

  WatchTeamMembersBloc(this._getTeamMembersUseCase)
      : super(WatchTeamMembersInitial()) {
    on<WatchTeamMembersStarted>((event, emit) async {
      emit(WatchTeamMembersLoading());
      final result = await _getTeamMembersUseCase.call(
        GetTeamMembersParams(
          workspaceId: event.workspaceId,
          teamId: event.teamId,
        ),
      );
      await result.fold(
        (failure) async => emit(
          WatchTeamMembersFailure(
            failureMessage(
              failure,
              fallback: 'Could not load team members. Please try again.',
            ),
          ),
        ),
        (stream) async {
          await emit.forEach<List<MemberEntity>>(
            stream,
            onData: (members) => WatchTeamMembersLoaded(members),
            onError: (error, _) => WatchTeamMembersFailure(
              failureMessage(
                error,
                fallback: 'Could not load team members. Please try again.',
              ),
            ),
          );
        },
      );
    });
  }
}
