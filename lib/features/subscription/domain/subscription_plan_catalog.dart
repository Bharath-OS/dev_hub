import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/workspace_creation_policy.dart';

class SubscriptionPlanDetails {
  final SubscriptionPlan plan;
  final String title;
  final String description;
  final int? monthlyPriceInr;
  final int? workspaceLimit;

  const SubscriptionPlanDetails({
    required this.plan,
    required this.title,
    required this.description,
    this.monthlyPriceInr,
    this.workspaceLimit,
  });
}

abstract final class SubscriptionPlanCatalog {
  static const proMonthlyInr = 1499;

  static const List<SubscriptionPlanDetails> all = [
    SubscriptionPlanDetails(
      plan: SubscriptionPlan.free,
      title: 'Free',
      description: 'Up to 3 workspaces you create',
      workspaceLimit: WorkspaceCreationPolicy.freeWorkspaceLimit,
    ),
    SubscriptionPlanDetails(
      plan: SubscriptionPlan.pro,
      title: 'Pro',
      description: 'Unlimited workspaces',
      monthlyPriceInr: proMonthlyInr,
    ),
  ];

  static SubscriptionPlanDetails forPlan(SubscriptionPlan plan) {
    return all.firstWhere((p) => p.plan == plan);
  }
}
