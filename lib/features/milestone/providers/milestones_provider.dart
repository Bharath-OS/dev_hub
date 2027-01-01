import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/milestone/domain/usecases/milestone_usecases.dart';
import 'package:dev_hub/features/milestone/params/milestone_params.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Override these in [ProviderScope] from `main.dart`.
final createMilestoneUseCaseProvider = Provider<CreateMilestoneUseCase>(
  (ref) =>
      throw UnimplementedError('createMilestoneUseCaseProvider not overridden'),
);

final updateMilestoneUseCaseProvider = Provider<UpdateMilestoneUseCase>(
  (ref) =>
      throw UnimplementedError('updateMilestoneUseCaseProvider not overridden'),
);

final deleteMilestoneUseCaseProvider = Provider<DeleteMilestoneUseCase>(
  (ref) =>
      throw UnimplementedError('deleteMilestoneUseCaseProvider not overridden'),
);

final getMilestonesUseCaseProvider = Provider<GetMilestonesUseCase>(
  (ref) =>
      throw UnimplementedError('getMilestonesUseCaseProvider not overridden'),
);

final adjustMilestoneCountsUseCaseProvider =
    Provider<AdjustMilestoneCountsUseCase>(
  (ref) => throw UnimplementedError(
    'adjustMilestoneCountsUseCaseProvider not overridden',
  ),
);

class MilestonesState {
  final List<MilestoneEntity> milestones;
  final bool isLoading;
  final bool isSubmitting;
  final String? error;

  const MilestonesState({
    this.milestones = const [],
    this.isLoading = false,
    this.isSubmitting = false,
    this.error,
  });

  List<MilestoneEntity> get openMilestones =>
      milestones.where((m) => m.isOpen).toList();

  List<MilestoneEntity> get closedMilestones =>
      milestones.where((m) => m.isClosed).toList();

  MilestonesState copyWith({
    List<MilestoneEntity>? milestones,
    bool? isLoading,
    bool? isSubmitting,
    String? error,
    bool clearError = false,
  }) {
    return MilestonesState(
      milestones: milestones ?? this.milestones,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Per-workspace milestone list. Family argument is [workspaceId].
final milestonesProvider =
    NotifierProvider.family<MilestonesNotifier, MilestonesState, String>(
  MilestonesNotifier.new,
);

class MilestonesNotifier extends Notifier<MilestonesState> {
  MilestonesNotifier(this.workspaceId);

  final String workspaceId;

  @override
  MilestonesState build() => const MilestonesState();

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await ref.read(getMilestonesUseCaseProvider).call(
          GetMilestonesParams(workspaceId: workspaceId),
        );
    result.fold(
      (failure) => state = state.copyWith(
        isLoading: false,
        error: failure.message,
      ),
      (models) {
        final sorted = models.map((m) => m.toEntity()).toList()
          ..sort((a, b) {
            final aDue = a.dueDate ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bDue = b.dueDate ?? DateTime.fromMillisecondsSinceEpoch(0);
            return aDue.compareTo(bDue);
          });
        state = state.copyWith(
          isLoading: false,
          milestones: sorted,
          clearError: true,
        );
      },
    );
  }

  Future<bool> create(CreateMilestoneParams params) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    final result = await ref.read(createMilestoneUseCaseProvider).call(params);
    return result.fold(
      (failure) {
        state = state.copyWith(
          isSubmitting: false,
          error: failure.message,
        );
        return false;
      },
      (model) {
        final entity = model.toEntity();
        state = state.copyWith(
          isSubmitting: false,
          milestones: [...state.milestones, entity],
          clearError: true,
        );
        return true;
      },
    );
  }

  Future<bool> update(UpdateMilestoneParams params) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    final result = await ref.read(updateMilestoneUseCaseProvider).call(params);
    return result.fold(
      (failure) {
        state = state.copyWith(
          isSubmitting: false,
          error: failure.message,
        );
        return false;
      },
      (model) {
        final entity = model.toEntity();
        state = state.copyWith(
          isSubmitting: false,
          milestones: [
            for (final m in state.milestones)
              if (m.id == entity.id) entity else m,
          ],
          clearError: true,
        );
        return true;
      },
    );
  }

  Future<bool> close(
    String milestoneId, {
    String? actorUid,
    String? actorLogin,
    String? actorName,
  }) {
    return update(
      UpdateMilestoneParams(
        workspaceId: workspaceId,
        milestoneId: milestoneId,
        state: 'closed',
        actorUid: actorUid,
        actorLogin: actorLogin,
        actorName: actorName,
      ),
    );
  }

  Future<bool> reopen(String milestoneId) {
    return update(
      UpdateMilestoneParams(
        workspaceId: workspaceId,
        milestoneId: milestoneId,
        state: 'open',
      ),
    );
  }

  Future<bool> delete(String milestoneId) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    final result = await ref.read(deleteMilestoneUseCaseProvider).call(
          DeleteMilestoneParams(
            workspaceId: workspaceId,
            milestoneId: milestoneId,
          ),
        );
    return result.fold(
      (failure) {
        state = state.copyWith(
          isSubmitting: false,
          error: failure.message,
        );
        return false;
      },
      (_) {
        state = state.copyWith(
          isSubmitting: false,
          milestones:
              state.milestones.where((m) => m.id != milestoneId).toList(),
          clearError: true,
        );
        return true;
      },
    );
  }

  /// Applies a local count delta after issue create/update/delete without
  /// waiting for a full reload.
  void applyLocalCountDelta({
    required String milestoneId,
    int openDelta = 0,
    int closedDelta = 0,
  }) {
    if (openDelta == 0 && closedDelta == 0) return;
    state = state.copyWith(
      milestones: [
        for (final m in state.milestones)
          if (m.id == milestoneId)
            m.copyWith(
              openIssueCount: (m.openIssueCount + openDelta).clamp(0, 1 << 30),
              closedIssueCount:
                  (m.closedIssueCount + closedDelta).clamp(0, 1 << 30),
              updatedAt: DateTime.now(),
            )
          else
            m,
      ],
    );
  }

  /// Replaces a milestone in local state with a freshly adjusted model.
  void upsertLocal(MilestoneEntity milestone) {
    final exists = state.milestones.any((m) => m.id == milestone.id);
    state = state.copyWith(
      milestones: exists
          ? [
              for (final m in state.milestones)
                if (m.id == milestone.id) milestone else m,
            ]
          : [...state.milestones, milestone],
    );
  }
}

/// Earliest open milestone by due date; falls back to most recently updated open.
final activeMilestoneProvider =
    Provider.family<MilestoneEntity?, String>((ref, workspaceId) {
  final state = ref.watch(milestonesProvider(workspaceId));
  final open = state.openMilestones;
  if (open.isEmpty) return null;

  final withDue = open.where((m) => m.dueDate != null).toList()
    ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
  if (withDue.isNotEmpty) return withDue.first;

  final byUpdated = [...open]
    ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return byUpdated.first;
});
