part of 'watch_milestones_bloc.dart';

sealed class WatchMilestonesState extends Equatable {
  const WatchMilestonesState();

  @override
  List<Object?> get props => [];
}

final class WatchMilestonesInitial extends WatchMilestonesState {}

final class WatchMilestonesLoading extends WatchMilestonesState {}

final class WatchMilestonesLoaded extends WatchMilestonesState {
  final List<MilestoneEntity> milestones;
  final String workspaceId;

  const WatchMilestonesLoaded({
    required this.milestones,
    required this.workspaceId,
  });

  List<MilestoneEntity> get openMilestones =>
      milestones.where((m) => m.isOpen).toList();

  List<MilestoneEntity> get closedMilestones =>
      milestones.where((m) => m.isClosed).toList();

  List<MilestoneEntity> get overdueMilestones =>
      openMilestones.where((m) => m.isOverdue).toList();

  /// Earliest open by due date; else most recently updated open.
  MilestoneEntity? get activeMilestone {
    final open = openMilestones;
    if (open.isEmpty) return null;
    final withDue = open.where((m) => m.dueDate != null).toList()
      ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    if (withDue.isNotEmpty) return withDue.first;
    final byUpdated = [...open]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return byUpdated.first;
  }

  @override
  List<Object?> get props => [milestones, workspaceId];
}

final class WatchMilestonesFailure extends WatchMilestonesState {
  final String message;

  const WatchMilestonesFailure(this.message);

  @override
  List<Object?> get props => [message];
}
