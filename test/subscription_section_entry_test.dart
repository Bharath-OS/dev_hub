import 'dart:async';

import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/profile/presentation/widgets/subscription_section.dart';
import 'package:dev_hub/features/subscription/data/repository/subscription_verify_repository.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/subscription_verify_result.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockVerifyRepo extends Mock implements SubscriptionVerifyRepository {}

void main() {
  late _MockAuthBloc auth;

  setUp(() {
    auth = _MockAuthBloc();
    final user = UserEntity(
      id: 'uid-entry',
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
  });

  Future<GoRouter> pumpEntry(
    WidgetTester tester, {
    UserBillingSnapshot? billing,
    Stream<UserBillingSnapshot>? billingStream,
    AuthState? authState,
    bool settle = true,
  }) async {
    if (authState != null) {
      when(() => auth.state).thenReturn(authState);
    }
    final stream = billingStream ?? Stream.value(billing!);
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
    final router = GoRouter(
      initialLocation: '/home/profile',
      routes: [
        GoRoute(
          path: '/home/profile',
          builder: (_, _) => Scaffold(
            body: ProviderScope(
              overrides: [
                userBillingSnapshotProvider(
                  'uid-entry',
                ).overrideWith((ref) => stream),
                subscriptionVerifyRepositoryProvider.overrideWithValue(
                  verifyRepo,
                ),
              ],
              child: BlocProvider<AuthBloc>.value(
                value: auth,
                child: const SubscriptionSection(),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutePaths.subscriptionManage,
          builder: (_, _) =>
              const Scaffold(body: Text('Plan & billing screen')),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    return router;
  }

  testWidgets('shows labeled Plan & billing entry with icon and status', (
    tester,
  ) async {
    await pumpEntry(
      tester,
      billing: UserBillingSnapshot.free(workspacesCreatedCount: 1),
    );

    expect(find.text('Plan & billing'), findsWidgets);
    expect(find.byKey(const ValueKey('profile-entry-plan')), findsOneWidget);
    expect(find.byIcon(Icons.workspace_premium), findsOneWidget);
    expect(find.textContaining('Free'), findsWidgets);
    expect(find.textContaining('Manage plan'), findsOneWidget);
  });

  testWidgets('tapping Plan & billing navigates to subscription manage', (
    tester,
  ) async {
    final router = await pumpEntry(tester, billing: UserBillingSnapshot.free());

    await tester.tap(find.byKey(const ValueKey('profile-entry-plan')));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, AppRoutePaths.subscriptionManage);
    expect(find.text('Plan & billing screen'), findsOneWidget);
  });

  testWidgets('Pro users still see Plan & billing entry with status', (
    tester,
  ) async {
    await pumpEntry(
      tester,
      billing: const UserBillingSnapshot(
        plan: SubscriptionPlan.pro,
        status: 'active',
        workspacesCreatedCount: 4,
      ),
    );

    expect(find.text('Plan & billing'), findsWidgets);
    expect(find.byKey(const ValueKey('profile-entry-plan')), findsOneWidget);
    expect(find.textContaining('Pro'), findsWidgets);
    expect(find.textContaining('Active'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('profile-entry-plan')));
    await tester.pumpAndSettle();
    expect(find.text('Plan & billing screen'), findsOneWidget);
  });

  testWidgets('org refresh keeps Pro on Plan and billing', (tester) async {
    final user = UserEntity(
      id: 'uid-entry',
      githubId: 1,
      githubUsername: 'sam',
      displayName: 'Sam',
      avatarUrl: null,
      email: 'sam@example.com',
      subscription: SubscriptionInfo(plan: 'pro', status: 'active'),
      createdAt: DateTime.utc(2026),
      lastSeen: DateTime.utc(2026),
    );
    await pumpEntry(
      tester,
      authState: AuthOrgVerifying(user),
      billing: const UserBillingSnapshot(
        plan: SubscriptionPlan.pro,
        status: 'active',
        workspacesCreatedCount: 4,
      ),
    );

    expect(find.textContaining('Pro'), findsWidgets);
    expect(find.textContaining('Free'), findsNothing);
    expect(find.textContaining('Active'), findsOneWidget);
  });

  testWidgets('loading does not show Free and Active', (tester) async {
    final pending = StreamController<UserBillingSnapshot>();
    addTearDown(pending.close);
    await pumpEntry(tester, billingStream: pending.stream, settle: false);

    expect(find.textContaining('Loading plan'), findsOneWidget);
    expect(find.textContaining('Free'), findsNothing);
    expect(find.textContaining('Active'), findsNothing);
  });

  testWidgets('pending payment shows Payment pending', (tester) async {
    await pumpEntry(
      tester,
      billing: const UserBillingSnapshot(
        plan: SubscriptionPlan.free,
        status: 'pending',
        workspacesCreatedCount: 0,
        razorpaySubscriptionId: 'sub_pending',
      ),
    );

    expect(find.textContaining('Payment pending'), findsOneWidget);
    expect(find.textContaining('Active'), findsNothing);
  });
}
