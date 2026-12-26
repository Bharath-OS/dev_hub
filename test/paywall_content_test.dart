import 'package:dev_hub/features/subscription/domain/razorpay_catalog_plan.dart';
import 'package:dev_hub/features/subscription/presentation/paywall/paywall_content.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows savings badge and subscribe CTA for yearly plan', (tester) async {
    final phone = TextEditingController();
    final plans = const [
      RazorpayCatalogPlan(
        id: 'plan_monthly',
        name: 'DevHub Pro Plan',
        description: '',
        amountPaise: 39900,
        currency: 'INR',
        period: 'monthly',
        interval: 1,
      ),
      RazorpayCatalogPlan(
        id: 'plan_yearly',
        name: 'DevHub Yearly Pro Plan',
        description: '',
        amountPaise: 399900,
        currency: 'INR',
        period: 'yearly',
        interval: 1,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaywallContent(
            plans: plans,
            selectedPlanId: 'plan_yearly',
            phase: PaywallUiPhase.ready,
            statusMessage: null,
            errorMessage: null,
            showPhoneField: false,
            phoneController: phone,
            onClose: () {},
            onRetryLoad: () {},
            onRestoreStatus: () {},
            onPlanSelected: (_) {},
            onSubscribe: () {},
          ),
        ),
      ),
    );

    expect(find.textContaining('Save 16%'), findsOneWidget);
    expect(find.textContaining('Subscribe for ₹3,999/year'), findsOneWidget);
    expect(find.textContaining('Unlimited workspaces'), findsWidgets);
  });
}