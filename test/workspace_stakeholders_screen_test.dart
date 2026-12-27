import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'dart:async';

import 'package:dev_hub/features/stakeholders/data/datasource/stakeholder_invite_delivery_datasource.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/reinvite_stakeholder_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/watch_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/presentation/pages/workspace_stakeholders_screen.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _FakeStakeholderRepository implements StakeholderRepository {
  _FakeStakeholderRepository(this._stream, {this.revokeError});

  final Stream<List<StakeholderEntity>> _stream;
  final Object? revokeError;
  final List<String> revoked = [];
  final List<String> resent = [];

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
  }) async {
    resent.add(stakeholderId);
  }

  @override
  Future<void> revokeStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    if (revokeError != null) throw revokeError!;
    revoked.add(stakeholderId);
  }

  @override
  Stream<List<StakeholderEntity>> watchStakeholders({
    required String workspaceId,
  }) => _stream;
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

StakeholderEntity _pending({required String id, DateTime? lastNotifiedAt}) {
  return StakeholderEntity(
    id: id,
    email: 'pending@example.com',
    status: StakeholderStatus.pending,
    inviteToken: 'tok',
    workspaceName: 'Test',
    invitedBy: 'uid',
    invitedAt: DateTime(2026, 1, 1),
    lastNotifiedAt:
        lastNotifiedAt ?? DateTime.now().subtract(const Duration(hours: 1)),
  );
}

class _FakeDeliveryDatasource implements StakeholderInviteDeliveryDatasource {
  _FakeDeliveryDatasource([this._stream = const Stream.empty()]);

  final Stream<List<StakeholderInviteDelivery>> _stream;

  @override
  Stream<List<StakeholderInviteDelivery>> watchDeliveries({
    required String workspaceId,
  }) => _stream;
}

Widget _host({
  required Widget child,
  required StakeholderRepository repo,
  StakeholderInviteDeliveryDatasource? deliveries,
}) {
  final auth = _MockAuthBloc();
  final user = _adminUser();
  when(() => auth.state).thenReturn(AuthSuccess(user));
  when(() => auth.stream).thenAnswer((_) => const Stream.empty());

  return ProviderScope(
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
        deliveries ?? _FakeDeliveryDatasource(Stream.value(const [])),
      ),
    ],
    child: BlocProvider<AuthBloc>.value(
      value: auth,
      child: MaterialApp(home: child),
    ),
  );
}

void main() {
  testWidgets('pending empty state explains stakeholders at 360px width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final repo = _FakeStakeholderRepository(Stream.value(const []));

    await tester.pumpWidget(
      _host(
        repo: repo,
        child: WorkspaceStakeholdersScreen(workspace: _workspace()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Stakeholders receive'), findsOneWidget);
  });

  testWidgets('revoke pending shows confirmation then calls repository', (
    tester,
  ) async {
    final repo = _FakeStakeholderRepository(
      Stream.value([_pending(id: 'stk-1')]),
    );

    await tester.pumpWidget(
      _host(
        repo: repo,
        child: WorkspaceStakeholdersScreen(workspace: _workspace()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Revoke'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revoke invite'));
    await tester.pumpAndSettle();

    expect(repo.revoked, ['stk-1']);
  });

  testWidgets('revoke permission-denied shows a friendly snackbar', (
    tester,
  ) async {
    final repo = _FakeStakeholderRepository(
      Stream.value([_pending(id: 'stk-denied')]),
      revokeError: Exception('[cloud_firestore/permission-denied] Missing'),
    );

    await tester.pumpWidget(
      _host(
        repo: repo,
        child: WorkspaceStakeholdersScreen(workspace: _workspace()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Revoke'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revoke invite'));
    await tester.pumpAndSettle();

    expect(repo.revoked, isEmpty);
    expect(
      find.textContaining('You do not have permission to revoke'),
      findsOneWidget,
    );
  });

  testWidgets('pending invite shows Sending then Failed with snackbar', (
    tester,
  ) async {
    final repo = _FakeStakeholderRepository(
      Stream.value([_pending(id: 'stk-mail')]),
    );
    final deliveryController =
        StreamController<List<StakeholderInviteDelivery>>.broadcast();

    addTearDown(deliveryController.close);

    await tester.pumpWidget(
      _host(
        repo: repo,
        deliveries: _FakeDeliveryDatasource(deliveryController.stream),
        child: WorkspaceStakeholdersScreen(workspace: _workspace()),
      ),
    );
    await tester.pumpAndSettle();

    // No delivery doc yet → Sending.
    expect(find.text('Sending'), findsOneWidget);

    deliveryController.add([
      const StakeholderInviteDelivery(
        stakeholderId: 'stk-mail',
        status: StakeholderInviteDeliveryStatus.failed,
        reason: 'Email authentication failed',
      ),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Failed'), findsWidgets);
    expect(find.textContaining('Email authentication failed'), findsWidgets);
    expect(find.text('Resend'), findsOneWidget);
  });
}
