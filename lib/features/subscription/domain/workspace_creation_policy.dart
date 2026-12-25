import 'dart:math';

import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';

/// Server rules mirror `freeWorkspaceLimit` on workspace **create**.
abstract final class WorkspaceCreationPolicy {
  static const int freeWorkspaceLimit = 3;

  static bool canCreateWorkspace({
    required SubscriptionPlan plan,
    required int workspacesCreatedCount,
    required int ownedAdminWorkspaceCount,
  }) {
    if (plan.isPro) return true;
    final effective = max(workspacesCreatedCount, ownedAdminWorkspaceCount);
    return effective < freeWorkspaceLimit;
  }
}
