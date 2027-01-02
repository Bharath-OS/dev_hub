import 'dart:async';

import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/data/datasource/user_billing_firestore_datasource.dart';
import 'package:dev_hub/features/subscription/data/repository/subscription_plans_repository.dart';
import 'package:dev_hub/features/subscription/data/repository/subscription_verify_repository.dart';
import 'package:dev_hub/features/subscription/domain/payments_messages.dart';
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

UserEntity _user() => UserEntity(
  id: 'user-1',
  githubId: 42,
  githubUsername: 'dev',
  displayName: 'Dev',
  avatarUrl: null,
  email: 'dev@example.com',
  subscription: null,
  createdAt: DateTime.utc(2026, 1, 1),
  lastSeen: DateTime.utc(2026, 1, 1),
);

void main() {
  setUpAll(() {
    registerFallbackValue(
      const UserBillingSnapshot(
        plan: SubscriptionPlan.free,
        status: 'pending',
        workspacesCreatedCount: 0,
      ),
    );
  });

  testWidgets('checkout success verifies then shows Pro', (tester) async {
    SharedPreferences.setMockInitialValues({
      'razorpay_customer_contact': '+919876543210',
    });

    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSuccess(_user()));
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

    final verifyRepo = _MockVerifyRepo();
    when(
      () => verifyRepo.verify(
        razorpayPaymentId: 'pay_ok',
        razorpaySubscriptionId: 'sub_ok',
        razorpaySignature: 'sig_ok',
      ),
    ).thenAnswer(
      (_) async =>
          right(const SubscriptionVerifyResult(plan: 'pro', status: 'active')),
    );

    final billingController = StreamController<UserBillingSnapshot>.broadcast();
    billingController.add(UserBillingSnapshot.free());

    final gateway = FakeRazorpayPaymentGateway(
      checkoutResult: const RazorpayCheckoutResult(
        outcome: RazorpayCheckoutOutcome.success,
        message: 'Payment received. Verifying your subscription…',
        paymentId: 'pay_ok',
        subscriptionId: 'sub_ok',
        signature: 'sig_ok',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionPlansRepositoryProvider.overrideWithValue(
            SubscriptionPlansRepository(datasource: callable),
          ),
          subscriptionVerifyRepositoryProvider.overrideWithValue(verifyRepo),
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
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.textContaining('You are on Pro'), findsOneWidget);
    verify(
      () => verifyRepo.verify(
        razorpayPaymentId: 'pay_ok',
        razorpaySubscriptionId: 'sub_ok',
        razorpaySignature: 'sig_ok',
      ),
    ).called(1);
    await billingController.close();
  });

  testWidgets('verify failure shows message and retry succeeds', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'razorpay_customer_contact': '+919876543210',
    });

    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSuccess(_user()));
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

    final verifyRepo = _MockVerifyRepo();
    var calls = 0;
    when(
      () => verifyRepo.verify(
        razorpayPaymentId: any(named: 'razorpayPaymentId'),
        razorpaySubscriptionId: any(named: 'razorpaySubscriptionId'),
        razorpaySignature: any(named: 'razorpaySignature'),
      ),
    ).thenAnswer((_) async {
      calls += 1;
      if (calls == 1) {
        return left(kVerifySubscriptionFailedMessage);
      }
      return right(
        const SubscriptionVerifyResult(plan: 'pro', status: 'active'),
      );
    });

    final billingController = StreamController<UserBillingSnapshot>.broadcast();
    billingController.add(UserBillingSnapshot.free());

    final gateway = FakeRazorpayPaymentGateway(
      checkoutResult: const RazorpayCheckoutResult(
        outcome: RazorpayCheckoutOutcome.success,
        paymentId: 'pay_retry',
        subscriptionId: 'sub_retry',
        signature: 'sig_retry',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionPlansRepositoryProvider.overrideWithValue(
            SubscriptionPlansRepository(datasource: callable),
          ),
          subscriptionVerifyRepositoryProvider.overrideWithValue(verifyRepo),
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
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.textContaining('could not confirm'), findsOneWidget);
    expect(find.byKey(const Key('paywall-retry-verify')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('paywall-retry-verify')));
    await tester.tap(find.byKey(const Key('paywall-retry-verify')));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.textContaining('You are on Pro'), findsOneWidget);
    expect(calls, 2);
    await billingController.close();
  });

  testWidgets('pending billing on load triggers reconcile verify', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'razorpay_customer_contact': '+919876543210',
    });

    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(AuthSuccess(_user()));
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

    final verifyRepo = _MockVerifyRepo();
    when(
      () => verifyRepo.verify(
        razorpayPaymentId: null,
        razorpaySubscriptionId: null,
        razorpaySignature: null,
      ),
    ).thenAnswer(
      (_) async =>
          right(const SubscriptionVerifyResult(plan: 'pro', status: 'active')),
    );

    const pending = UserBillingSnapshot(
      plan: SubscriptionPlan.free,
      status: 'pending',
      workspacesCreatedCount: 0,
      razorpaySubscriptionId: 'sub_stuck',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionPlansRepositoryProvider.overrideWithValue(
            SubscriptionPlansRepository(datasource: callable),
          ),
          subscriptionVerifyRepositoryProvider.overrideWithValue(verifyRepo),
          userBillingDatasourceProvider.overrideWithValue(
            UserBillingFirestoreDatasource.forStream(Stream.value(pending)),
          ),
          userBillingSnapshotProvider(
            'user-1',
          ).overrideWith((ref) => Stream.value(pending)),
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

    await tester.pump();
    await tester.pumpAndSettle();

    verify(
      () => verifyRepo.verify(
        razorpayPaymentId: null,
        razorpaySubscriptionId: null,
        razorpaySignature: null,
      ),
    ).called(1);
    expect(find.textContaining('You are on Pro'), findsOneWidget);
  });
}
