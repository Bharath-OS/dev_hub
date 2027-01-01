import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/stakeholders/data/datasource/stakeholder_invite_delivery_datasource.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_profile.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_profile_lookup.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/reinvite_stakeholder_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/watch_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/presentation/pages/workspace_stakeholders_screen.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _FakeStakeholderRepository implements StakeholderRepository {
  _FakeStakeholderRepository(this.stakeholders);

  final List<StakeholderEntity> stakeholders;

  @override
  Future<void> inviteStakeholders({
    required String workspaceId,
    required String workspaceName,
    required String invitedByUid,
    String invitedByDisplayName = '',
    required List<String> emails,
  }) async {}

  @override
  Future<void> reinviteStakeholder({
    required String workspaceId,
    required String stakeholderId,
  }) async {}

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
  }) => Stream.value(stakeholders);
}

class _FakeProfiles implements StakeholderProfileLookup {
  _FakeProfiles(this.profiles);

  final Map<String, StakeholderProfile> profiles;

  @override
  Future<Map<String, StakeholderProfile>> loadProfiles({
    required String workspaceId,
  }) async => profiles;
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

StakeholderEntity _stakeholder({
  required String id,
  required String email,
  required StakeholderStatus status,
  String? linkedAuthUid,
}) {
  return StakeholderEntity(
    id: id,
    email: email,
    status: status,
    inviteToken: 'tok',
    workspaceName: 'Test',
    invitedBy: 'uid',
    invitedAt: DateTime(2026, 1, 1),
    linkedAuthUid: linkedAuthUid,
    lastNotifiedAt: DateTime(2026, 1, 1),
  );
}

Future<void> _pump(
  WidgetTester tester, {
  required List<StakeholderEntity> stakeholders,
  Map<String, StakeholderProfile> profiles = const {},
}) async {
  final auth = _MockAuthBloc();
  when(() => auth.state).thenReturn(AuthSuccess(_adminUser()));
  when(() => auth.stream).thenAnswer((_) => const Stream.empty());
  final repo = _FakeStakeholderRepository(stakeholders);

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
        stakeholderProfileLookupProvider.overrideWithValue(
          _FakeProfiles(profiles),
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
  testWidgets('pending stakeholder list shows only the email', (tester) async {
    await _pump(
      tester,
      stakeholders: [
        _stakeholder(
          id: 'stk-pending',
          email: 'pending@example.com',
          status: StakeholderStatus.pending,
        ),
      ],
      profiles: const {
        'stk-pending': StakeholderProfile(
          displayName: 'Should Not Show',
          photoUrl: 'https://example.com/pending.png',
        ),
      },
    );

    expect(find.text('pending@example.com'), findsOneWidget);
    expect(find.text('Should Not Show'), findsNothing);
    expect(find.byKey(const Key('stakeholder-avatar-stk-pending')), findsNothing);
  });

  testWidgets('accepted stakeholder list shows Google name and profile picture', (
    tester,
  ) async {
    await _pump(
      tester,
      stakeholders: [
        _stakeholder(
          id: 'stk-accepted',
          email: 'accepted@example.com',
          status: StakeholderStatus.accepted,
          linkedAuthUid: 'google-uid',
        ),
      ],
      profiles: const {
        'stk-accepted': StakeholderProfile(
          displayName: 'Pat Google',
          photoUrl: 'https://example.com/pat.png',
        ),
      },
    );

    await tester.tap(find.text('Accepted'));
    await tester.pumpAndSettle();

    expect(find.text('Pat Google'), findsOneWidget);
    expect(
      find.byKey(const Key('stakeholder-avatar-stk-accepted')),
      findsOneWidget,
    );
  });

  testWidgets(
    'rejected stakeholder list shows Google name, profile picture, and email',
    (tester) async {
      await _pump(
        tester,
        stakeholders: [
          _stakeholder(
            id: 'stk-rejected',
            email: 'rejected@example.com',
            status: StakeholderStatus.rejected,
            linkedAuthUid: 'google-uid',
          ),
        ],
        profiles: const {
          'stk-rejected': StakeholderProfile(
            displayName: 'Riley Google',
            photoUrl: 'https://example.com/riley.png',
          ),
        },
      );

      await tester.tap(find.text('Rejected'));
      await tester.pumpAndSettle();

      expect(find.text('Riley Google'), findsOneWidget);
      expect(find.text('rejected@example.com'), findsOneWidget);
      expect(
        find.byKey(const Key('stakeholder-avatar-stk-rejected')),
        findsOneWidget,
      );
    },
  );
}
