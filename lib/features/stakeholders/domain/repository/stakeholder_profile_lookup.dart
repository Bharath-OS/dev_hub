import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_profile.dart';

abstract interface class StakeholderProfileLookup {
  Future<Map<String, StakeholderProfile>> loadProfiles({
    required String workspaceId,
  });
}

/// Used until the app wires the callable that reads Google profiles.
class EmptyStakeholderProfileLookup implements StakeholderProfileLookup {
  const EmptyStakeholderProfileLookup();

  @override
  Future<Map<String, StakeholderProfile>> loadProfiles({
    required String workspaceId,
  }) async => const {};
}
