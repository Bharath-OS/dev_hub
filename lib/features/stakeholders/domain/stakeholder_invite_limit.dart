import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';

class StakeholderInviteLimitException implements Exception {
  const StakeholderInviteLimitException();

  String get message => StakeholderInviteLimit.freePlanLimitMessage;

  @override
  String toString() => message;
}

/// Free workspaces may keep two pending or accepted stakeholders.
abstract final class StakeholderInviteLimit {
  static const int freeStakeholderLimit = 2;

  static const String freePlanLimitMessage =
      "You can't invite more than two stakeholders on the free plan. "
      'Upgrade to Pro to invite more.';

  static int activeCount(List<StakeholderEntity> existing) {
    return existing
        .where(
          (stakeholder) =>
              stakeholder.status == StakeholderStatus.pending ||
              stakeholder.status == StakeholderStatus.accepted,
        )
        .length;
  }

  static bool canInvite({
    required SubscriptionPlan plan,
    required List<StakeholderEntity> existing,
    required int additionalCount,
  }) {
    if (additionalCount <= 0 || plan.isPro) return true;
    return activeCount(existing) + additionalCount <= freeStakeholderLimit;
  }

  static void ensureCanInvite({
    required SubscriptionPlan plan,
    required List<StakeholderEntity> existing,
    required int additionalCount,
  }) {
    if (!canInvite(
      plan: plan,
      existing: existing,
      additionalCount: additionalCount,
    )) {
      throw const StakeholderInviteLimitException();
    }
  }
}
