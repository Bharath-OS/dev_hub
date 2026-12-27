import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_catalog_plan.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/paywall/paywall_content.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/subscription_test_doubles.dart';

void main() {
  Widget paywall({
    required List<RazorpayCatalogPlan> plans,
    PaywallUiPhase phase = PaywallUiPhase.ready,
    String? errorMessage,
    String? statusMessage,
    String? phoneErrorText,
    bool showPhone = false,
    TextEditingController? phone,
    UserBillingSnapshot? existingPro,
    required Size viewSize,
  }) {
    final controller = phone ?? TextEditingController();
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: viewSize),
        child: Scaffold(
          body: PaywallContent(
            plans: plans,
            selectedPlanId: plans.isEmpty
                ? null
                : (plans.length > 1 ? 'plan_yearly' : plans.first.id),
            phase: phase,
            statusMessage: statusMessage,
            errorMessage: errorMessage,
            phoneErrorText: phoneErrorText,
            showPhoneField: showPhone,
            phoneController: controller,
            existingProBilling: existingPro,
            onClose: () {},
            onRetryLoad: () {},
            onRestoreStatus: () {},
            onPlanSelected: (_) {},
            onSubscribe: () {},
          ),
        ),
      ),
    );
  }

  testWidgets('shows savings badge and subscribe CTA for yearly plan', (
    tester,
  ) async {
    final phone = TextEditingController();
    await tester.pumpWidget(
      paywall(
        plans: const [kTestMonthlyPlan, kTestYearlyPlan],
        phone: phone,
        viewSize: const Size(390, 844),
      ),
    );

    expect(find.textContaining('Save 16%'), findsOneWidget);
    expect(find.textContaining('Subscribe for ₹3,999/year'), findsOneWidget);
    expect(find.textContaining('Unlimited workspaces'), findsWidgets);
  });

  testWidgets('shows loading indicator while plans load', (tester) async {
    await tester.pumpWidget(
      paywall(
        plans: const [],
        phase: PaywallUiPhase.loadingPlans,
        viewSize: const Size(390, 844),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('shows plan load error and retry', (tester) async {
    await tester.pumpWidget(
      paywall(
        plans: const [],
        errorMessage: 'Could not load plans',
        viewSize: const Size(390, 844),
      ),
    );

    expect(find.text('Could not load plans'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('already subscribed hides purchase CTA', (tester) async {
    final existing = UserBillingSnapshot(
      plan: SubscriptionPlan.pro,
      status: 'active',
      workspacesCreatedCount: 2,
      renewsAt: DateTime.utc(2027, 1, 15),
    );

    await tester.pumpWidget(
      paywall(
        plans: const [kTestMonthlyPlan, kTestYearlyPlan],
        phase: PaywallUiPhase.alreadySubscribed,
        existingPro: existing,
        viewSize: const Size(390, 844),
      ),
    );

    expect(find.textContaining('You are on Pro'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.textContaining('Subscribe for'), findsNothing);
  });

  testWidgets('layout fits narrow width without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      paywall(
        plans: const [kTestMonthlyPlan, kTestYearlyPlan],
        viewSize: const Size(360, 800),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile validation uses field errorText with error colors', (
    tester,
  ) async {
    const message = 'Enter a valid mobile number to continue.';
    await tester.pumpWidget(
      paywall(
        plans: const [kTestMonthlyPlan, kTestYearlyPlan],
        showPhone: true,
        phoneErrorText: message,
        viewSize: const Size(390, 844),
      ),
    );

    final field = tester.widget<TextField>(
      find.byKey(const Key('paywall-phone-field')),
    );
    expect(field.decoration?.errorText, message);
    expect(field.decoration?.errorStyle?.color, AppColors.error);
    expect(
      field.decoration?.errorStyle?.fontSize,
      AppTextStyles.caption.fontSize,
    );
    // Attached to the field — not duplicated as a plain status line.
    expect(find.text(message), findsOneWidget);
  });
}
