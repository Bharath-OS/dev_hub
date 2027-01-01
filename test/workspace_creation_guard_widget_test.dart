import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/data/repository/subscription_plans_repository.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_catalog_plan.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:dev_hub/features/subscription/presentation/workspace_creation_guard.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/firebase_test_bootstrap.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockWorkspaceBloc extends Mock implements WorkspaceBloc {}

class _FakePlansRepository extends SubscriptionPlansRepository {
  @override
  Future<Either<String, List<RazorpayCatalogPlan>>> fetchPlans() async {
    return right(const [
      RazorpayCatalogPlan(
        id: 'plan_monthly',
        name: 'DevHub Pro Plan',
        description: '',
        amountPaise: 39900,
        currency: 'INR',
        period: 'monthly',
        interval: 1,
      ),
    ]);
  }
}

UserEntity _user() => UserEntity(
  id: 'uid-1',
  githubId: 7,
  githubUsername: 'dev',
  displayName: 'Dev',
  avatarUrl: '',
  email: 'dev@example.com',
  subscription: null,
  createdAt: DateTime(2026),
  lastSeen: DateTime(2026),
  currentRole: 'admin',
);

List<WorkspaceEntity> _ownedWorkspaces() => List.generate(
  3,
  (i) => WorkspaceEntity(
    id: 'w$i',
    name: 'Hub $i',
    orgId: '1',
    githubOrgLogin: 'acme',
    repositoryName: 'acme/r',
    adminId: '7',
    adminUids: const ['7'],
  ),
);

class _GuardButton extends ConsumerWidget {
  const _GuardButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: FilledButton(
          onPressed: () async {
            await ensureCanCreateWorkspace(context, ref);
          },
          child: const Text('Try create'),
        ),
      ),
    );
  }
}

void main() {
  setUpAll(ensureFirebaseForTests);

  testWidgets('fourth workspace on free plan opens paywall route', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    final workspaceBloc = _MockWorkspaceBloc();

    when(() => auth.state).thenReturn(AuthOrgAdminSuccess(_user()));
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(
      () => workspaceBloc.state,
    ).thenReturn(WorkspaceLoaded(_ownedWorkspaces()));
    when(() => workspaceBloc.stream).thenAnswer((_) => const Stream.empty());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userBillingSnapshotProvider('uid-1').overrideWith(
            (ref) => Stream.value(
              UserBillingSnapshot.free(workspacesCreatedCount: 3),
            ),
          ),
          subscriptionPlansRepositoryProvider.overrideWithValue(
            _FakePlansRepository(),
          ),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<WorkspaceBloc>.value(value: workspaceBloc),
          ],
          child: const MaterialApp(home: _GuardButton()),
        ),
      ),
    );

    await tester.tap(find.text('Try create'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Upgrade to '), findsOneWidget);
    expect(find.text('Pro'), findsOneWidget);
    expect(find.text('Unlock the full power of DevHub'), findsOneWidget);
  });
}
