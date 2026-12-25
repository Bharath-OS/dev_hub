import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';

/// Merges per-team call history streams into one list (newest first).
List<TeamCallEntity> mergeCallHistories(
  List<List<TeamCallEntity>> perTeamLists, {
  int limit = 50,
}) {
  if (perTeamLists.isEmpty) return const [];

  final byId = <String, TeamCallEntity>{};
  for (final list in perTeamLists) {
    for (final call in list) {
      final existing = byId[call.id];
      if (existing == null || call.createdAt.isAfter(existing.createdAt)) {
        byId[call.id] = call;
      }
    }
  }

  final merged = byId.values.toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  if (limit <= 0 || merged.length <= limit) return merged;
  return merged.take(limit).toList();
}
