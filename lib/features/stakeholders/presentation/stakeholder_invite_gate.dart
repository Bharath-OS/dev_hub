import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_limit.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/stakeholder_invite_limit_dialog.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Reads the caller's plan before an invite. A failed billing read is free.
Future<SubscriptionPlan> readStakeholderInvitePlan(
  WidgetRef ref, {
  required String uid,
  SubscriptionInfo? fallback,
}) async {
  // Billing is autoDispose. A bare read can drop the provider before the
  // stream emits, which would hide a Pro plan and block a valid invite.
  final subscription = ref.listenManual(
    userBillingSnapshotProvider(uid),
    (_, _) {},
  );
  try {
    final loaded = subscription.read().asData?.value;
    if (loaded != null) return loaded.plan;
    final snapshot = await ref.read(userBillingSnapshotProvider(uid).future);
    return snapshot.plan;
  } catch (_) {
    if (fallback != null) {
      return SubscriptionPlanX.fromWire(fallback.plan);
    }
    return SubscriptionPlan.free;
  } finally {
    subscription.close();
  }
}

/// Returns the plan when the invite may proceed. Otherwise shows the upgrade
/// modal and returns null.
Future<SubscriptionPlan?> ensureStakeholderInviteAllowed({
  required BuildContext context,
  required WidgetRef ref,
  required String uid,
  required List<StakeholderEntity> existing,
  required int additionalCount,
  SubscriptionInfo? fallbackSubscription,
}) async {
  final plan = await readStakeholderInvitePlan(
    ref,
    uid: uid,
    fallback: fallbackSubscription,
  );
  if (StakeholderInviteLimit.canInvite(
    plan: plan,
    existing: existing,
    additionalCount: additionalCount,
  )) {
    return plan;
  }
  if (context.mounted) {
    await showStakeholderInviteLimitDialog(context);
  }
  return null;
}
