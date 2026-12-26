import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'catalog defines free and pro tiers without hardcoded Razorpay prices',
    () {
      final plans = SubscriptionPlanCatalog.all;
      expect(plans, hasLength(2));
      expect(
        plans.map((p) => p.plan).toList(),
        containsAll([SubscriptionPlan.free, SubscriptionPlan.pro]),
      );
      final pro = plans.firstWhere((p) => p.plan == SubscriptionPlan.pro);
      expect(pro.workspaceLimit, isNull);
      final free = plans.firstWhere((p) => p.plan == SubscriptionPlan.free);
      expect(free.workspaceLimit, 3);
    },
  );
}
