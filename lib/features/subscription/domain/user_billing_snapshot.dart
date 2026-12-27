import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';

class UserBillingSnapshot {
  final SubscriptionPlan plan;
  final String status;
  final int workspacesCreatedCount;
  final String? razorpaySubscriptionId;
  final DateTime? renewsAt;
  final DateTime? cancelledAt;

  const UserBillingSnapshot({
    required this.plan,
    required this.status,
    required this.workspacesCreatedCount,
    this.razorpaySubscriptionId,
    this.renewsAt,
    this.cancelledAt,
  });

  bool get needsPendingVerification =>
      status == 'pending' &&
      razorpaySubscriptionId != null &&
      razorpaySubscriptionId!.isNotEmpty;

  factory UserBillingSnapshot.free({int workspacesCreatedCount = 0}) {
    return UserBillingSnapshot(
      plan: SubscriptionPlan.free,
      status: 'active',
      workspacesCreatedCount: workspacesCreatedCount,
    );
  }

  factory UserBillingSnapshot.fromUserFields({
    SubscriptionInfo? subscription,
    int workspacesCreatedCount = 0,
  }) {
    if (subscription == null) {
      return UserBillingSnapshot.free(
        workspacesCreatedCount: workspacesCreatedCount,
      );
    }
    return UserBillingSnapshot(
      plan: SubscriptionPlanX.fromWire(subscription.plan),
      status: subscription.status,
      workspacesCreatedCount: workspacesCreatedCount,
      razorpaySubscriptionId: subscription.razorpaySubscriptionId,
      renewsAt: subscription.renewsAt,
      cancelledAt: subscription.cancelledAt,
    );
  }
}
