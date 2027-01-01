import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/stakeholders/data/datasource/stakeholder_invite_delivery_datasource.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_limit.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/reinvite_stakeholder_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/watch_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/presentation/pages/workspace_stakeholders_screen.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/invite_stakeholders_sheet.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/workspace_stakeholders_quick_entry.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _RecordingRepo implements StakeholderRepository {
  _RecordingRepo(this.existing);

  final List<StakeholderEntity> existing;
  final List<String> reinvited = [];
  final List<List<String>> invites = [];

  @override
  Future<void> inviteStakeholders({
    required String workspaceId,
    required String workspaceName,
    required String invitedByUid,
    String invitedByDisplayName = '',
    required List<String> emails,
  }) async {
    invites.add(List.of(emails));
  }

  @override
  Future<void> reinviteStakeholder({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    reinvited.add(stakeholderId);
  }

  @override
  Future<void> resendStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {}

  @override
  Future<void> revokeStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {}

  @override
  Stream<List<StakeholderEntity>> watchStakeholders({
    required String workspaceId,
  }) => Stream.value(existing);
}

class _FakeDeliveryDatasource implements StakeholderInviteDeliveryDatasource {
  @override
  Stream<List<StakeholderInviteDelivery>> watchDeliveries({
    required String workspaceId,
  }) => Stream.value(const []);
}

UserEntity _adminUser() {
  return UserEntity(
    id: 'firebase-admin',
    githubId: 42,
    githubUsername: 'admin',
    displayName: 'Admin',
    email: 'admin@example.com',
    avatarUrl: null,
    subscription: null,
    createdAt: DateTime(2026),
    lastSeen: DateTime(2026),
  );
}

WorkspaceEntity _workspace() {
  return WorkspaceEntity(
    id: 'ws-test',
    name: 'Test Workspace',
    adminId: '42',
    adminUids: const ['42'],
    orgId: '1',
    githubOrgLogin: 'org',
    repositoryName: 'repo',
  );
}

StakeholderEntity _entity(String id, StakeholderStatus status) {
  return StakeholderEntity(
    id: id,
    email: '$id@example.com',
    status: status,
    inviteToken: 'tok',
    workspaceName: 'Test',
    invitedBy: 'uid',
    invitedAt: DateTime(2026, 1, 1),
    lastNotifiedAt: DateTime(2026, 1, 1),
  );
}

final _twoActive = [
  _entity('pending-one', StakeholderStatus.pending),
  _entity('accepted-two', StakeholderStatus.accepted),
];

UserBillingSnapshot _billing(SubscriptionPlan plan) {
  return UserBillingSnapshot(
    plan: plan,
    status: 'active',
    workspacesCreatedCount: 0,
  );
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  required _RecordingRepo repo,
  required SubscriptionPlan plan,
}) async {
  final auth = _MockAuthBloc();
  when(() => auth.state).thenReturn(AuthSuccess(_adminUser()));
  when(() => auth.stream).thenAnswer((_) => const Stream.empty());

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        watchStakeholdersUseCaseProvider.overrideWithValue(
          WatchStakeholdersUseCase(repo),
        ),
        inviteStakeholdersUseCaseProvider.overrideWithValue(
          InviteStakeholdersUseCase(repo),
        ),
        reinviteStakeholderUseCaseProvider.overrideWithValue(
          ReinviteStakeholderUseCase(repo),
        ),
        stakeholderInviteDeliveryDatasourceProvider.overrideWithValue(
          _FakeDeliveryDatasource(),
        ),
        userBillingSnapshotProvider('firebase-admin').overrideWith(
          (ref) => Stream.value(_billing(plan)),
        ),
      ],
      child: BlocProvider<AuthBloc>.value(
        value: auth,
        child: MaterialApp(
          home: WorkspaceStakeholdersScreen(workspace: _workspace()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'free plan at two stakeholders shows the upgrade modal instead of inviting',
    (tester) async {
      final repo = _RecordingRepo(_twoActive);
      await _pumpScreen(tester, repo: repo, plan: SubscriptionPlan.free);

      await tester.tap(find.widgetWithText(FloatingActionButton, 'Invite'));
      await tester.pumpAndSettle();

      expect(find.text(StakeholderInviteLimit.freePlanLimitMessage), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Upgrade to Pro'), findsOneWidget);
      expect(find.byType(InviteStakeholdersSheet), findsNothing);
      expect(repo.invites, isEmpty);
    },
  );

  testWidgets('pro plan can open invite after two stakeholders', (tester) async {
    final repo = _RecordingRepo(_twoActive);
    await _pumpScreen(tester, repo: repo, plan: SubscriptionPlan.pro);

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Invite'));
    await tester.pumpAndSettle();

    expect(find.byType(InviteStakeholdersSheet), findsOneWidget);
    expect(find.text(StakeholderInviteLimit.freePlanLimitMessage), findsNothing);
  });

  testWidgets(
    'free plan reinvite shows the upgrade modal when slots are full',
    (tester) async {
      final repo = _RecordingRepo([
        ..._twoActive,
        _entity('rejected-three', StakeholderStatus.rejected),
      ]);
      await _pumpScreen(tester, repo: repo, plan: SubscriptionPlan.free);

      await tester.tap(find.text('Rejected'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Re-invite'));
      await tester.pumpAndSettle();

      expect(find.text(StakeholderInviteLimit.freePlanLimitMessage), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Upgrade to Pro'), findsOneWidget);
      expect(repo.reinvited, isEmpty);
    },
  );

  testWidgets(
    'free plan invite sheet blocks a send that would pass two stakeholders',
    (tester) async {
      final repo = _RecordingRepo([
        _entity('pending-one', StakeholderStatus.pending),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            inviteStakeholdersUseCaseProvider.overrideWithValue(
              InviteStakeholdersUseCase(repo),
            ),
            watchStakeholdersUseCaseProvider.overrideWithValue(
              WatchStakeholdersUseCase(repo),
            ),
            reinviteStakeholderUseCaseProvider.overrideWithValue(
              ReinviteStakeholderUseCase(repo),
            ),
            userBillingSnapshotProvider('uid').overrideWith(
              (ref) => Stream.value(_billing(SubscriptionPlan.free)),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: InviteStakeholdersSheet(
                workspaceId: 'ws',
                workspaceName: 'Demo',
                invitedByUid: 'uid',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'two@example.com three@example.com',
      );
      await tester.tap(find.text('Send invites'));
      await tester.pumpAndSettle();

      expect(find.text(StakeholderInviteLimit.freePlanLimitMessage), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Upgrade to Pro'), findsOneWidget);
      expect(repo.invites, isEmpty);
    },
  );

  testWidgets(
    'free workspace invite entry shows the upgrade modal at the limit',
    (tester) async {
      final auth = _MockAuthBloc();
      when(() => auth.state).thenReturn(AuthSuccess(_adminUser()));
      when(() => auth.stream).thenAnswer((_) => const Stream.empty());
      final repo = _RecordingRepo(_twoActive);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            watchStakeholdersUseCaseProvider.overrideWithValue(
              WatchStakeholdersUseCase(repo),
            ),
            inviteStakeholdersUseCaseProvider.overrideWithValue(
              InviteStakeholdersUseCase(repo),
            ),
            reinviteStakeholderUseCaseProvider.overrideWithValue(
              ReinviteStakeholderUseCase(repo),
            ),
            userBillingSnapshotProvider('firebase-admin').overrideWith(
              (ref) => Stream.value(_billing(SubscriptionPlan.free)),
            ),
          ],
          child: BlocProvider<AuthBloc>.value(
            value: auth,
            child: MaterialApp(
              home: Scaffold(
                body: WorkspaceStakeholdersQuickEntry(workspace: _workspace()),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('stakeholder-entry-invite')));
      await tester.pumpAndSettle();

      expect(find.text(StakeholderInviteLimit.freePlanLimitMessage), findsOneWidget);
      expect(find.byType(InviteStakeholdersSheet), findsNothing);
    },
  );
}
