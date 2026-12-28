import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/milestone/data/models/milestone_model.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/milestone/domain/usecases/milestone_usecases.dart';
import 'package:dev_hub/features/milestone/params/milestone_params.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'watch_milestones_event.dart';
part 'watch_milestones_state.dart';

/// Continuously watches `Workspaces/{workspaceId}/Milestones` (same pattern as
/// [WatchTeamBloc] / workspace streams).
class WatchMilestonesBloc
    extends Bloc<WatchMilestonesEvent, WatchMilestonesState> {
  final WatchMilestonesUseCase _watchMilestonesUseCase;

  WatchMilestonesBloc(this._watchMilestonesUseCase)
      : super(WatchMilestonesInitial()) {
    on<WatchAllMilestonesEvent>(_onWatchAll);
  }

  Future<void> _onWatchAll(
    WatchAllMilestonesEvent event,
    Emitter<WatchMilestonesState> emit,
  ) async {
    emit(WatchMilestonesLoading());
    final result = await _watchMilestonesUseCase(
      GetMilestonesParams(workspaceId: event.workspaceId),
    );

    await result.fold(
      (failure) async => emit(
        WatchMilestonesFailure(
          failureMessage(
            failure,
            fallback: 'Could not load milestones. Please try again.',
          ),
        ),
      ),
      (stream) async {
        await emit.forEach<List<MilestoneModel>>(
          stream,
          onData: (models) => WatchMilestonesLoaded(
            milestones: models.map((m) => m.toEntity()).toList(),
            workspaceId: event.workspaceId,
          ),
          onError: (error, _) => WatchMilestonesFailure(
            failureMessage(
              error,
              fallback: 'Could not load milestones. Please try again.',
            ),
          ),
        );
      },
    );
  }
}
