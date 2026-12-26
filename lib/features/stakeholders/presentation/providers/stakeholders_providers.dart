import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/reinvite_stakeholder_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/watch_stakeholders_usecase.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final watchStakeholdersUseCaseProvider = Provider<WatchStakeholdersUseCase>(
  (ref) => throw UnimplementedError(
    'watchStakeholdersUseCaseProvider not overridden',
  ),
);

final inviteStakeholdersUseCaseProvider = Provider<InviteStakeholdersUseCase>(
  (ref) => throw UnimplementedError(
    'inviteStakeholdersUseCaseProvider not overridden',
  ),
);

final reinviteStakeholderUseCaseProvider = Provider<ReinviteStakeholderUseCase>(
  (ref) => throw UnimplementedError(
    'reinviteStakeholderUseCaseProvider not overridden',
  ),
);

final workspaceStakeholdersProvider = StreamProvider.autoDispose
    .family<List<StakeholderEntity>, String>((ref, workspaceId) {
      final useCase = ref.watch(watchStakeholdersUseCaseProvider);
      return useCase(workspaceId);
    });
