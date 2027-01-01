import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/domain/billing_invoice.dart';
import 'package:dev_hub/features/subscription/domain/billing_management_state.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:dev_hub/features/subscription/presentation/screens/billing_invoices_screen.dart';
import 'package:dev_hub/features/subscription/presentation/screens/subscription_settings_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

void main() {
  Future<void> pumpBilling(
    WidgetTester tester,
    Size viewSize, {
    required UserBillingSnapshot billing,
    BillingManagementState? management,
    Widget home = const SubscriptionSettingsScreen(),
    List<BillingInvoice>? invoices,
  }) async {
    final auth = _MockAuthBloc();
    final user = UserEntity(
      id: 'uid-1',
      githubId: 1,
      githubUsername: 'sam',
      displayName: 'Sam',
      avatarUrl: null,
      email: 'sam@example.com',
      subscription: SubscriptionInfo(plan: 'free', status: 'active'),
      createdAt: DateTime.utc(2026),
      lastSeen: DateTime.utc(2026),
    );
    when(() => auth.state).thenReturn(AuthSuccess(user));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    tester.view.physicalSize = viewSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userBillingSnapshotProvider(
            'uid-1',
          ).overrideWith((ref) => Stream.value(billing)),
          if (management != null)
            billingManagementProvider(
              'uid-1',
            ).overrideWith((ref) async => management),
          if (invoices != null)
            billingInvoicesProvider(
              'uid-1',
            ).overrideWith((ref) async => invoices),
        ],
        child: MaterialApp(
          home: BlocProvider<AuthBloc>.value(value: auth, child: home),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('free plan matches the billing layout at 360px', (tester) async {
    await pumpBilling(
      tester,
      const Size(360, 900),
      billing: UserBillingSnapshot.free(workspacesCreatedCount: 2),
    );

    expect(find.text('Plan & Billing'), findsOneWidget);
    expect(find.text('Your Subscription'), findsOneWidget);
    expect(find.text('Current Plan'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('View plans and pricing'), findsOneWidget);
    expect(find.text('Next renewal'), findsOneWidget);
    expect(
      find.text('Upgrade to a Pro plan to set a renewal date'),
      findsOneWidget,
    );
    expect(find.text('Billing history & invoices'), findsOneWidget);
    expect(find.text('Cancel subscription'), findsNothing);
    await tester.scrollUntilVisible(
      find.textContaining('Terms of Service', findRichText: true),
      240,
    );
    expect(
      find.textContaining('Terms of Service', findRichText: true),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('pro renewal date comes from the billing snapshot', (
    tester,
  ) async {
    await pumpBilling(
      tester,
      const Size(1280, 900),
      billing: UserBillingSnapshot(
        plan: SubscriptionPlan.pro,
        status: 'active',
        workspacesCreatedCount: 5,
        period: 'monthly',
        renewsAt: DateTime.utc(2027, 3, 1),
      ),
      management: BillingManagementState(
        plan: 'pro',
        status: 'active',
        period: 'monthly',
        renewsAt: DateTime.utc(2027, 3, 1),
        canCancel: true,
        serverNow: DateTime.utc(2027, 2, 1),
      ),
    );

    expect(find.text('Pro'), findsOneWidget);
    expect(find.text('Monthly Pro for DevHub'), findsOneWidget);
    expect(find.text('1 Mar 2027'), findsOneWidget);
    expect(find.text('Cancel subscription'), findsOneWidget);
    expect(find.text('View plans and pricing'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('start day keeps cancel closed with the server date', (
    tester,
  ) async {
    await pumpBilling(
      tester,
      const Size(390, 900),
      billing: const UserBillingSnapshot(
        plan: SubscriptionPlan.pro,
        status: 'active',
        workspacesCreatedCount: 1,
        period: 'yearly',
        razorpaySubscriptionId: 'sub_1',
      ),
      management: BillingManagementState(
        plan: 'pro',
        status: 'active',
        period: 'yearly',
        canCancel: false,
        cancelBlockedReason: 'start_day',
        cancelAvailableAt: DateTime.utc(2026, 4, 2, 18, 30),
        serverNow: DateTime.utc(2026, 4, 2, 4, 30),
      ),
    );

    expect(find.text('Cancel subscription'), findsOneWidget);
    expect(find.textContaining('Cancel opens on 3 Apr 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('invoice list shows server paid date, amount, and status', (
    tester,
  ) async {
    await pumpBilling(
      tester,
      const Size(390, 900),
      billing: UserBillingSnapshot.free(),
      home: const BillingInvoicesScreen(),
      invoices: [
        BillingInvoice(
          id: 'inv_1',
          status: 'paid',
          amountPaise: 39900,
          currency: 'INR',
          paidAt: DateTime.utc(2026, 4, 1, 6),
          shortUrl: 'https://rzp.io/i/inv_1',
        ),
      ],
    );

    expect(find.text('Invoices'), findsOneWidget);
    expect(find.text('1 Apr 2026'), findsOneWidget);
    expect(find.text('paid'), findsOneWidget);
    expect(find.text('₹399'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty invoice list says there are no invoices yet', (
    tester,
  ) async {
    await pumpBilling(
      tester,
      const Size(390, 900),
      billing: UserBillingSnapshot.free(),
      home: const BillingInvoicesScreen(),
      invoices: const [],
    );

    expect(find.text('There are no invoices yet.'), findsOneWidget);
  });
}
