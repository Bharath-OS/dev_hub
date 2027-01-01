import 'package:dev_hub/features/stakeholders/data/datasource/stakeholder_invite_delivery_datasource.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_profile.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_profile_lookup.dart';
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

final stakeholderProfileLookupProvider = Provider<StakeholderProfileLookup>(
  (ref) => const EmptyStakeholderProfileLookup(),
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

/// Google name and photo for accepted and rejected stakeholders, keyed by id.
final workspaceStakeholderProfilesProvider = FutureProvider.autoDispose
    .family<Map<String, StakeholderProfile>, String>((ref, workspaceId) async {
      final stakeholders = await ref.watch(
        workspaceStakeholdersProvider(workspaceId).future,
      );
      final needsProfiles = stakeholders.any(
        (stakeholder) => stakeholder.status != StakeholderStatus.pending,
      );
      if (!needsProfiles) return const {};
      try {
        return await ref
            .watch(stakeholderProfileLookupProvider)
            .loadProfiles(workspaceId: workspaceId);
      } catch (_) {
        return const {};
      }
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
