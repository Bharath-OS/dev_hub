import 'dart:math' as math;

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_catalog_plan.dart';
import 'package:dev_hub/features/subscription/domain/subscription_price_formatter.dart';
import 'package:dev_hub/features/subscription/presentation/paywall/paywall_content.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _relativeLuminance(Color c) {
  double channel(double v) {
    final s = v <= 0.03928
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return s;
  }

  // Color.r/g/b are 0–1 in current Flutter.
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('primary CTA colors meet WCAG AA 4.5:1', () {
    expect(
      _contrastRatio(AppColors.primaryContainer, AppColors.white),
      greaterThanOrEqualTo(4.5),
    );
    final disabledBg = AppColors.primaryContainer.withValues(alpha: 0.72);
    final blended = Color.alphaBlend(disabledBg, AppColors.white);
    expect(_contrastRatio(blended, AppColors.white), greaterThanOrEqualTo(4.5));
  });

  testWidgets('paywall CTA stays blank of a fallback price while plans load', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final phone = TextEditingController();
    addTearDown(phone.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.appTheme,
        home: Scaffold(
          body: PaywallContent(
            phase: PaywallUiPhase.loadingPlans,
            plans: const [],
            selectedPlanId: null,
            statusMessage: null,
            errorMessage: null,
            showPhoneField: false,
            phoneController: phone,
            onPlanSelected: (_) {},
            onSubscribe: () {},
            onClose: () {},
            onRestoreStatus: () {},
            onRetryLoad: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Loading plans'), findsOneWidget);
    expect(find.textContaining('Subscribe for'), findsNothing);
    expect(
      find.textContaining(SubscriptionPriceFormatter.ctaPriceLabel()),
      findsNothing,
    );
  });

  testWidgets('paywall CTA shows selected plan price', (tester) async {
    final phone = TextEditingController();
    addTearDown(phone.dispose);

    const plans = [
      RazorpayCatalogPlan(
        id: 'plan_m',
        name: 'Monthly',
        description: 'Pro monthly',
        period: 'monthly',
        amountPaise: 39900,
        currency: 'INR',
        interval: 1,
      ),
      RazorpayCatalogPlan(
        id: 'plan_y',
        name: 'Yearly',
        description: 'Pro yearly',
        period: 'yearly',
        amountPaise: 399900,
        currency: 'INR',
        interval: 1,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.appTheme,
        home: Scaffold(
          body: PaywallContent(
            phase: PaywallUiPhase.ready,
            plans: plans,
            selectedPlanId: 'plan_m',
            statusMessage: null,
            errorMessage: null,
            showPhoneField: false,
            phoneController: phone,
            onPlanSelected: (_) {},
            onSubscribe: () {},
            onClose: () {},
            onRestoreStatus: () {},
            onRetryLoad: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Subscribe for ₹399/month'), findsOneWidget);
  });
}
