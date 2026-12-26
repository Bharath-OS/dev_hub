import 'dart:async';

import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/reinvite_stakeholder_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/watch_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/invite_stakeholders_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

class InMemoryStakeholderRepository implements StakeholderRepository {
  InMemoryStakeholderRepository() : _controller = StreamController.broadcast();

  final StreamController<List<StakeholderEntity>> _controller;
  final Map<String, StakeholderEntity> _docs = {};
  int _seq = 0;

  @override
  Stream<List<StakeholderEntity>> watchStakeholders({
    required String workspaceId,
  }) {
    _emit();
    return _controller.stream;
  }

  void _emit() {
    final list = _docs.values.toList()
      ..sort((a, b) => b.invitedAt.compareTo(a.invitedAt));
    if (!_controller.isClosed) {
      _controller.add(list);
    }
  }

  @override
  Future<void> inviteStakeholders({
    required String workspaceId,
    required String workspaceName,
    required String invitedByUid,
    String invitedByDisplayName = '',
    required List<String> emails,
  }) async {
    final now = DateTime.now().toUtc();
    for (final email in emails) {
      final id = 'stk-${++_seq}';
      _docs[id] = StakeholderEntity(
        id: id,
        email: email,
        status: StakeholderStatus.pending,
        inviteToken: 'token-$id',
        workspaceName: workspaceName,
        invitedBy: invitedByUid,
        invitedAt: now,
        lastNotifiedAt: now,
      );
    }
    _emit();
  }

  @override
  Future<void> reinviteStakeholder({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    final existing = _docs[stakeholderId];
    if (existing == null) return;
    final now = DateTime.now().toUtc();
    _docs[stakeholderId] = StakeholderEntity(
      id: existing.id,
      email: existing.email,
      status: StakeholderStatus.pending,
      inviteToken: 'token-re-${existing.id}',
      workspaceName: existing.workspaceName,
      invitedBy: existing.invitedBy,
      invitedAt: now,
      lastNotifiedAt: now,
    );
    _emit();
  }

  @override
  Future<void> resendStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    final existing = _docs[stakeholderId];
    if (existing == null) return;
    _docs[stakeholderId] = StakeholderEntity(
      id: existing.id,
      email: existing.email,
      status: existing.status,
      inviteToken: existing.inviteToken,
      workspaceName: existing.workspaceName,
      invitedBy: existing.invitedBy,
      invitedAt: existing.invitedAt,
      lastNotifiedAt: DateTime.now().toUtc(),
    );
    _emit();
  }

  @override
  Future<void> revokeStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    _docs.remove(stakeholderId);
    _emit();
  }

  void dispose() {
    _controller.close();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('invite → pending → resend → revoke (fake repository)', (
    tester,
  ) async {
    final repo = InMemoryStakeholderRepository();
    addTearDown(repo.dispose);

    final invite = InviteStakeholdersUseCase(repo);
    final mutations = ReinviteStakeholderUseCase(repo);
    final watch = WatchStakeholdersUseCase(repo);

    await invite(
      workspaceId: 'ws',
      workspaceName: 'Alpha',
      invitedByUid: 'admin',
      emails: ['guest@example.com'],
      inviterEmail: 'admin@example.com',
      existingStakeholders: const [],
    );

    final afterInvite = await watch('ws').first;
    expect(afterInvite, hasLength(1));
    expect(afterInvite.first.status, StakeholderStatus.pending);
    final id = afterInvite.first.id;

    await mutations.resendPending(
      workspaceId: 'ws',
      stakeholder: afterInvite.first,
    );

    final afterResend = await watch('ws').first;
    expect(
      afterResend.first.lastNotifiedAt!.isAfter(
        afterInvite.first.lastNotifiedAt!,
      ),
      isTrue,
    );

    await mutations.revokePending(
      workspaceId: 'ws',
      stakeholder: afterResend.first,
    );

    final afterRevoke = await watch('ws').first;
    expect(afterRevoke, isEmpty);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          inviteStakeholdersUseCaseProvider.overrideWithValue(invite),
          reinviteStakeholderUseCaseProvider.overrideWithValue(mutations),
          watchStakeholdersUseCaseProvider.overrideWithValue(watch),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: InviteStakeholdersSheet(
              workspaceId: 'ws',
              workspaceName: 'Alpha',
              invitedByUid: 'admin',
              inviterEmail: 'admin@example.com',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Invite stakeholders'), findsOneWidget);

    // Flow above already exercised domain; sheet smoke keeps widget tree valid.
    expect(id, isNotEmpty);
  });
}
