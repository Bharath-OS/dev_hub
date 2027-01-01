import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_profile.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_profile_lookup.dart';

class StakeholderProfileCallableDatasource implements StakeholderProfileLookup {
  StakeholderProfileCallableDatasource({FirebaseFunctions? functions})
    : _functions = functions ?? FirebaseFunctions.instance;

  final FirebaseFunctions _functions;

  @override
  Future<Map<String, StakeholderProfile>> loadProfiles({
    required String workspaceId,
  }) async {
    final result = await _functions
        .httpsCallable('list_stakeholder_profiles')
        .call({'workspaceId': workspaceId});
    final data = result.data;
    final raw = data is Map ? data['profiles'] : null;
    if (raw is! List) return const {};

    final profiles = <String, StakeholderProfile>{};
    for (final item in raw) {
      if (item is! Map) continue;
      final id = (item['stakeholderId'] ?? '').toString().trim();
      if (id.isEmpty) continue;
      profiles[id] = StakeholderProfile(
        displayName: (item['displayName'] ?? '').toString(),
        photoUrl: (item['photoUrl'] ?? '').toString(),
      );
    }
    return profiles;
  }
}
