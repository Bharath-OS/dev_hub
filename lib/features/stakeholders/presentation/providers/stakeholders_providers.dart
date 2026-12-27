import 'package:dev_hub/features/stakeholders/data/datasource/stakeholder_invite_delivery_datasource.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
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

final stakeholderInviteDeliveryDatasourceProvider =
    Provider<StakeholderInviteDeliveryDatasource>(
      (ref) => throw UnimplementedError(
        'stakeholderInviteDeliveryDatasourceProvider not overridden',
      ),
    );

final workspaceStakeholdersProvider = StreamProvider.autoDispose
    .family<List<StakeholderEntity>, String>((ref, workspaceId) {
      final useCase = ref.watch(watchStakeholdersUseCaseProvider);
      return useCase(workspaceId);
    });

final workspaceStakeholderInviteDeliveriesProvider = StreamProvider.autoDispose
    .family<List<StakeholderInviteDelivery>, String>((ref, workspaceId) {
      final datasource = ref.watch(stakeholderInviteDeliveryDatasourceProvider);
      return datasource.watchDeliveries(workspaceId: workspaceId);
    });

/// Keys of delivery-failure snackbars already shown this app session
/// (`stakeholderId|updatedAtMillis`) so reopening Stakeholders does not
/// re-announce old failures.
class AnnouncedStakeholderDeliveryFailureKeys extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void markAnnounced(Iterable<String> keys) {
    state = {...state, ...keys};
  }
}

final announcedStakeholderDeliveryFailureKeysProvider =
    NotifierProvider<AnnouncedStakeholderDeliveryFailureKeys, Set<String>>(
      AnnouncedStakeholderDeliveryFailureKeys.new,
    );
