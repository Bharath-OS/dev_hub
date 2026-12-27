import 'dart:async';

import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/data/datasource/user_billing_firestore_datasource.dart';
import 'package:dev_hub/features/subscription/data/repository/subscription_plans_repository.dart';
import 'package:dev_hub/features/subscription/data/repository/subscription_verify_repository.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/subscription_verify_result.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/paywall/paywall_screen.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_verify_notifier.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/helpers/subscription_test_doubles.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockVerifyRepo extends Mock implements SubscriptionVerifyRepository {}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('paywall yearly checkout pending then active', (tester) async {
    SharedPreferences.setMockInitialValues({
      'razorpay_customer_contact': '+919876543210',
    });

    final auth = _MockAuthBloc();
    when(() => auth.state).thenReturn(
      AuthSuccess(
        UserEntity(
          id: 'integration-user',
          githubId: 7,
          githubUsername: 'qa',
          displayName: 'QA',
          avatarUrl: null,
          email: 'qa@example.com',
          subscription: null,
          createdAt: DateTime.utc(2026, 1, 1),
          lastSeen: DateTime.utc(2026, 1, 1),
        ),
      ),
    );
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());

    final callable = MockSubscriptionCallableDatasource();
    when(() => callable.listSubscriptionPlans()).thenAnswer(
      (_) async => {
        'plans': [
          {
            'id': 'plan_monthly',
            'name': 'Monthly',
            'amount': 39900,
            'currency': 'INR',
            'period': 'monthly',
            'interval': 1,
          },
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

    final gateway = FakeRazorpayPaymentGateway();
    final verifyRepo = _MockVerifyRepo();
    when(
      () => verifyRepo.verify(
        razorpayPaymentId: any(named: 'razorpayPaymentId'),
        razorpaySubscriptionId: any(named: 'razorpaySubscriptionId'),
        razorpaySignature: any(named: 'razorpaySignature'),
      ),
    ).thenAnswer(
      (_) async => right(
        const SubscriptionVerifyResult(plan: 'free', status: 'pending'),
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

    expect(find.textContaining('Save 16%'), findsOneWidget);

    await tester.tap(find.textContaining('Subscribe for ₹3,999/year'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(gateway.lastPlanId, 'plan_yearly');
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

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
}
