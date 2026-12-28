import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/teams_management/domain/usecases/get_teams_use_case.dart';
import 'package:dev_hub/features/teams_management/params/team_params.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/entity/team_entity.dart';

part 'watch_team_event.dart';
part 'watch_team_state.dart';

class WatchTeamBloc extends Bloc<WatchTeamEvent, WatchTeamState> {
  final GetTeamsUseCase _getTeamsUseCase;

  WatchTeamBloc(this._getTeamsUseCase) : super(WatchTeamInitial()) {
    on<WatchAllTeamsEvent>((event, emit) async {
      emit(TeamsLoadingState());
      final result = await _getTeamsUseCase.call(
        TeamParams(
          workspaceId: event.workspaceId,
          memberId: event.memberId,
          memberUsername: event.memberUsername,
        ),
      );
      await result.fold(
        (failure) async => emit(
          WatchTeamsFailure(
            failureMessage(
              failure,
              fallback: 'Could not load teams. Please try again.',
            ),
          ),
        ),
        (stream) async {
          await emit.forEach<List<TeamEntity>>(
            stream,
            onData: (teams) => TeamLoaded(teams),
            onError: (error, _) => WatchTeamsFailure(
              failureMessage(
                error,
                fallback: 'Could not load teams. Please try again.',
              ),
            ),
          );
        },
      );
    });
  }
}
