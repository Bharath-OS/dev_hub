import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:dev_hub/features/subscription/presentation/screens/subscription_settings_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

void main() {
  Future<void> pumpAt(
    WidgetTester tester,
    Size viewSize, {
    required UserBillingSnapshot billing,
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
          userBillingSnapshotProvider('uid-1').overrideWith(
            (ref, _) => Stream.value(billing),
          ),
        ],
        child: MaterialApp(
          home: BlocProvider<AuthBloc>.value(
            value: auth,
            child: const SubscriptionSettingsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('plan and billing readable at 360px', (tester) async {
    await pumpAt(
      tester,
      const Size(360, 900),
      billing: UserBillingSnapshot.free(workspacesCreatedCount: 2),
    );

    expect(find.text('Plan & billing'), findsOneWidget);
    expect(find.text('Current plan'), findsOneWidget);
    expect(find.text('Upgrade to Pro'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pro user shows renew copy at 1280px width', (tester) async {
    await pumpAt(
      tester,
      const Size(1280, 900),
      billing: UserBillingSnapshot(
        plan: SubscriptionPlan.pro,
        status: 'active',
        workspacesCreatedCount: 5,
        renewsAt: DateTime.utc(2027, 3, 1),
      ),
    );

    expect(find.text('Pro'), findsWidgets);
    expect(find.textContaining('Renews on'), findsOneWidget);
    expect(find.text('Upgrade to Pro'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}