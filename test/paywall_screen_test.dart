import 'dart:async';

import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/data/datasource/user_billing_firestore_datasource.dart';
import 'package:dev_hub/features/subscription/data/repository/subscription_plans_repository.dart';
import 'package:dev_hub/features/subscription/data/repository/subscription_verify_repository.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/subscription_verify_result.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/paywall/paywall_screen.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/subscription_test_doubles.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockVerifyRepo extends Mock implements SubscriptionVerifyRepository {}

_MockVerifyRepo _pendingVerifyRepo() {
  final repo = _MockVerifyRepo();
  when(
    () => repo.verify(
      razorpayPaymentId: any(named: 'razorpayPaymentId'),
      razorpaySubscriptionId: any(named: 'razorpaySubscriptionId'),
      razorpaySignature: any(named: 'razorpaySignature'),
    ),
  ).thenAnswer(
    (_) async =>
        right(const SubscriptionVerifyResult(plan: 'free', status: 'pending')),
  );
  return repo;
}

UserEntity _testUser({SubscriptionInfo? subscription}) => UserEntity(
  id: 'user-1',
  githubId: 42,
  githubUsername: 'dev',
  displayName: 'Dev',
  avatarUrl: null,
  email: 'dev@example.com',
  subscription: subscription,
  createdAt: DateTime.utc(2026, 1, 1),
  lastSeen: DateTime.utc(2026, 1, 1),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('checkout success shows activating then active', (tester) async {
    final auth = _MockAuthBloc();
    final user = _testUser();
    when(() => auth.state).thenReturn(AuthSuccess(user));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    final callable = MockSubscriptionCallableDatasource();
    when(() => callable.listSubscriptionPlans()).thenAnswer(
      (_) async => {
        'plans': [
          {
            'id': 'plan_yearly',
            'name': 'Yearly',
            'amount': 399900,
            'currency': 'INR',
            'period': 'yearly',
            'interval': 1,
          },
          {
            'id': 'plan_monthly',
            'name': 'Monthly',
            'amount': 39900,
            'currency': 'INR',
            'period': 'monthly',
            'interval': 1,
          },
        ],
      },
    );

    final billingController = StreamController<UserBillingSnapshot>.broadcast();
    billingController.add(UserBillingSnapshot.free());

    final gateway = FakeRazorpayPaymentGateway();
    SharedPreferences.setMockInitialValues({
      'razorpay_customer_contact': '+919876543210',
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionPlansRepositoryProvider.overrideWithValue(
            SubscriptionPlansRepository(datasource: callable),
          ),
          subscriptionVerifyRepositoryProvider.overrideWithValue(
            _pendingVerifyRepo(),
          ),
          userBillingDatasourceProvider.overrideWithValue(
            UserBillingFirestoreDatasource.forStream(billingController.stream),
          ),
          razorpayPaymentGatewayProvider.overrideWithValue(gateway),
        ],
        child: MaterialApp(
          home: BlocProvider<AuthBloc>.value(
            value: auth,
            child: const PaywallScreen(),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();
    billingController.add(UserBillingSnapshot.free());
    await tester.pump();

    final subscribe = find.textContaining('Subscribe for');
    await tester.ensureVisible(subscribe);
    await tester.tap(subscribe);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byKey(const Key('paywall-phone-field')), findsNothing);
    expect(find.textContaining('Activating your Pro plan'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsWidgets);

    billingController.add(
      const UserBillingSnapshot(
        plan: SubscriptionPlan.pro,
        status: 'active',
        workspacesCreatedCount: 1,
      ),
    );
    await tester.pump();

    expect(find.textContaining('You are on Pro'), findsOneWidget);
    await billingController.close();
  });

  testWidgets('opens in already-subscribed mode for Pro users', (tester) async {
    final auth = _MockAuthBloc();
    final user = _testUser(
      subscription: SubscriptionInfo(
        plan: 'pro',
        status: 'active',
        period: 'yearly',
        renewsAt: DateTime.utc(2027, 6, 1),
      ),
    );
    when(() => auth.state).thenReturn(AuthSuccess(user));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    final callable = MockSubscriptionCallableDatasource();
    when(() => callable.listSubscriptionPlans()).thenAnswer(
      (_) async => {
        'plans': [
          {
            'id': 'plan_yearly',
            'name': 'Yearly',
            'amount': 399900,
            'currency': 'INR',
            'period': 'yearly',
            'interval': 1,
          },
        ],
      },
    );

    final billingController = StreamController<UserBillingSnapshot>.broadcast();
    billingController.add(
      const UserBillingSnapshot(
        plan: SubscriptionPlan.pro,
        status: 'active',
        workspacesCreatedCount: 4,
        renewsAt: null,
      ),
    );

    const proBilling = UserBillingSnapshot(
      plan: SubscriptionPlan.pro,
      status: 'active',
      workspacesCreatedCount: 4,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionPlansRepositoryProvider.overrideWithValue(
            SubscriptionPlansRepository(datasource: callable),
          ),
          userBillingDatasourceProvider.overrideWithValue(
            UserBillingFirestoreDatasource.forStream(billingController.stream),
          ),
          userBillingSnapshotProvider(
            'user-1',
          ).overrideWith((ref) => Stream.value(proBilling)),
        ],
        child: MaterialApp(
          home: BlocProvider<AuthBloc>.value(
            value: auth,
            child: const PaywallScreen(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.textContaining('You are on Pro'), findsOneWidget);
    expect(find.textContaining('Subscribe for'), findsNothing);
    await billingController.close();
  });

  testWidgets('pay asks for a mobile number only when preferences have none', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final user = _testUser();
    when(() => auth.state).thenReturn(AuthSuccess(user));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    final callable = MockSubscriptionCallableDatasource();
    when(() => callable.listSubscriptionPlans()).thenAnswer(
      (_) async => {
        'plans': [
          {
            'id': 'plan_yearly',
            'name': 'Yearly',
            'amount': 399900,
            'currency': 'INR',
            'period': 'yearly',
            'interval': 1,
          },
        ],
      },
    );

    final billingController = StreamController<UserBillingSnapshot>.broadcast();
    billingController.add(UserBillingSnapshot.free());
    SharedPreferences.setMockInitialValues({});
    final gateway = FakeRazorpayPaymentGateway();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionPlansRepositoryProvider.overrideWithValue(
            SubscriptionPlansRepository(datasource: callable),
          ),
          subscriptionVerifyRepositoryProvider.overrideWithValue(
            _pendingVerifyRepo(),
          ),
          userBillingDatasourceProvider.overrideWithValue(
            UserBillingFirestoreDatasource.forStream(billingController.stream),
          ),
          razorpayPaymentGatewayProvider.overrideWithValue(gateway),
        ],
        child: MaterialApp(
          home: BlocProvider<AuthBloc>.value(
            value: auth,
            child: const PaywallScreen(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    billingController.add(UserBillingSnapshot.free());
    await tester.pump();
    expect(find.byKey(const Key('paywall-phone-field')), findsNothing);

    final subscribe = find.textContaining('Subscribe for');
    await tester.ensureVisible(subscribe);
    await tester.tap(subscribe);
    await tester.pumpAndSettle();

    expect(find.text('Mobile number'), findsWidgets);
    expect(
      find.textContaining('DevHub saves it only on this device'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('paywall-phone-country')), findsOneWidget);
    expect(gateway.lastContact, isNull);

    await tester.enterText(find.byKey(const Key('paywall-phone-field')), '123');
    await tester.tap(find.byKey(const Key('paywall-phone-continue')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('paywall-phone-error')), findsOneWidget);
    expect(gateway.lastContact, isNull);

    await tester.enterText(
      find.byKey(const Key('paywall-phone-field')),
      '9876543210',
    );
    await tester.tap(find.byKey(const Key('paywall-phone-continue')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    expect(gateway.lastContact, '+919876543210');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('razorpay_customer_contact'), '+919876543210');

    await billingController.close();
  });

  testWidgets('cancel on the phone dialog leaves checkout unstarted', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final user = _testUser();
    when(() => auth.state).thenReturn(AuthSuccess(user));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    final callable = MockSubscriptionCallableDatasource();
    when(() => callable.listSubscriptionPlans()).thenAnswer(
      (_) async => {
        'plans': [
          {
            'id': 'plan_yearly',
            'name': 'Yearly',
            'amount': 399900,
            'currency': 'INR',
            'period': 'yearly',
            'interval': 1,
          },
        ],
      },
    );

    final billingController = StreamController<UserBillingSnapshot>.broadcast();
    billingController.add(UserBillingSnapshot.free());
    SharedPreferences.setMockInitialValues({});
    final gateway = FakeRazorpayPaymentGateway();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionPlansRepositoryProvider.overrideWithValue(
            SubscriptionPlansRepository(datasource: callable),
          ),
          subscriptionVerifyRepositoryProvider.overrideWithValue(
            _pendingVerifyRepo(),
          ),
          userBillingDatasourceProvider.overrideWithValue(
            UserBillingFirestoreDatasource.forStream(billingController.stream),
          ),
          razorpayPaymentGatewayProvider.overrideWithValue(gateway),
        ],
        child: MaterialApp(
          home: BlocProvider<AuthBloc>.value(
            value: auth,
            child: const PaywallScreen(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    billingController.add(UserBillingSnapshot.free());
    await tester.pump();
    final subscribe = find.textContaining('Subscribe for');
    await tester.ensureVisible(subscribe);
    await tester.tap(subscribe);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('paywall-phone-field')), findsNothing);
    expect(find.textContaining('Subscribe for'), findsOneWidget);
    expect(gateway.lastContact, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('razorpay_customer_contact'), isNull);

    await billingController.close();
  });

  testWidgets('web checkout dismiss returns the paywall to ready', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSuccess(_testUser()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    final callable = MockSubscriptionCallableDatasource();
    when(() => callable.listSubscriptionPlans()).thenAnswer(
      (_) async => {
        'plans': [
          {
            'id': 'plan_yearly',
            'name': 'Yearly',
            'amount': 399900,
            'currency': 'INR',
            'period': 'yearly',
            'interval': 1,
          },
        ],
      },
    );

    final billingController = StreamController<UserBillingSnapshot>.broadcast();
    billingController.add(UserBillingSnapshot.free());
    SharedPreferences.setMockInitialValues({
      'razorpay_customer_contact': '+919876543210',
    });

    final gateway = FakeRazorpayPaymentGateway(
      checkoutResult: const RazorpayCheckoutResult(
        outcome: RazorpayCheckoutOutcome.cancelled,
        message: 'Payment cancelled',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionPlansRepositoryProvider.overrideWithValue(
            SubscriptionPlansRepository(datasource: callable),
          ),
          subscriptionVerifyRepositoryProvider.overrideWithValue(
            _pendingVerifyRepo(),
          ),
          userBillingDatasourceProvider.overrideWithValue(
            UserBillingFirestoreDatasource.forStream(billingController.stream),
          ),
          razorpayPaymentGatewayProvider.overrideWithValue(gateway),
        ],
        child: MaterialApp(
          home: BlocProvider<AuthBloc>.value(
            value: auth,
            child: const PaywallScreen(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    billingController.add(UserBillingSnapshot.free());
    await tester.pump();

    final subscribe = find.textContaining('Subscribe for');
    await tester.ensureVisible(subscribe);
    await tester.tap(subscribe);
    await tester.pumpAndSettle();

    expect(find.text('Payment cancelled'), findsOneWidget);
    expect(find.textContaining('Subscribe for'), findsOneWidget);
    await billingController.close();
  });

  testWidgets('Restore verifies a pending payment again', (tester) async {
    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSuccess(_testUser()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    final callable = MockSubscriptionCallableDatasource();
    when(() => callable.listSubscriptionPlans()).thenAnswer(
      (_) async => {
        'plans': [
          {
            'id': 'plan_yearly',
            'name': 'Yearly',
            'amount': 399900,
            'currency': 'INR',
            'period': 'yearly',
            'interval': 1,
          },
        ],
      },
    );
    when(
      () => callable.refreshRazorpaySubscription(),
    ).thenAnswer((_) async => {'plan': 'free', 'status': 'pending'});

    final verifyRepo = _MockVerifyRepo();
    when(
      () => verifyRepo.verify(
        razorpayPaymentId: null,
        razorpaySubscriptionId: null,
        razorpaySignature: null,
      ),
    ).thenAnswer(
      (_) async =>
          right(const SubscriptionVerifyResult(plan: 'free', status: 'pending')),
    );

    const pending = UserBillingSnapshot(
      plan: SubscriptionPlan.free,
      status: 'pending',
      workspacesCreatedCount: 0,
      razorpaySubscriptionId: 'sub_pending',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionPlansRepositoryProvider.overrideWithValue(
            SubscriptionPlansRepository(datasource: callable),
          ),
          subscriptionCallableDatasourceProvider.overrideWithValue(callable),
          subscriptionVerifyRepositoryProvider.overrideWithValue(verifyRepo),
          userBillingSnapshotProvider(
            'user-1',
          ).overrideWith((ref) => Stream.value(pending)),
          userBillingDatasourceProvider.overrideWithValue(
            UserBillingFirestoreDatasource.forStream(Stream.value(pending)),
          ),
          razorpayPaymentGatewayProvider.overrideWithValue(
            FakeRazorpayPaymentGateway(),
          ),
        ],
        child: MaterialApp(
          home: BlocProvider<AuthBloc>.value(
            value: auth,
            child: const PaywallScreen(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    verify(
      () => verifyRepo.verify(
        razorpayPaymentId: null,
        razorpaySubscriptionId: null,
        razorpaySignature: null,
      ),
    ).called(1);

    await tester.ensureVisible(find.text('Restore / refresh status'));
    await tester.tap(find.text('Restore / refresh status'));
    await tester.pumpAndSettle();

    verify(
      () => verifyRepo.verify(
        razorpayPaymentId: null,
        razorpaySubscriptionId: null,
        razorpaySignature: null,
      ),
    ).called(1);
    verify(() => callable.refreshRazorpaySubscription()).called(1);
  });
}
