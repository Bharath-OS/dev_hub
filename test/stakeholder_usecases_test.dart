import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_email.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_list_filter.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_validation.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_resend_policy.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/reinvite_stakeholder_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingStakeholderRepository implements StakeholderRepository {
  List<String>? lastInviteEmails;
  String? lastReinviteId;
  String? lastResendId;
  String? lastRevokeId;

  @override
  Future<void> inviteStakeholders({
    required String workspaceId,
    required String workspaceName,
    required String invitedByUid,
    String invitedByDisplayName = '',
    required List<String> emails,
  }) async {
    lastInviteEmails = emails;
  }

  @override
  Future<void> reinviteStakeholder({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    lastReinviteId = stakeholderId;
  }

  @override
  Future<void> resendStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    lastResendId = stakeholderId;
  }

  @override
  Future<void> revokeStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {
    lastRevokeId = stakeholderId;
  }

  @override
  Stream<List<StakeholderEntity>> watchStakeholders({
    required String workspaceId,
  }) => Stream.value(const []);
}

StakeholderEntity _entity({
  required String id,
  required String email,
  required StakeholderStatus status,
  DateTime? lastNotifiedAt,
}) {
  return StakeholderEntity(
    id: id,
    email: email,
    status: status,
    inviteToken: 'token',
    workspaceName: 'WS',
    invitedBy: 'uid',
    invitedAt: DateTime(2026, 1, id.hashCode % 28 + 1),
    lastNotifiedAt: lastNotifiedAt,
  );
}

void main() {
  group('StakeholderEmail', () {
    test('dedupe normalizes case and trims', () {
      expect(
        StakeholderEmail.dedupeAndNormalize([
          ' A@b.com ',
          'a@b.com',
          'C@d.com',
          '',
        ]),
        ['a@b.com', 'c@d.com'],
      );
    });

    test('validates common addresses', () {
      expect(StakeholderEmail.isValid('not-an-email'), isFalse);
      expect(StakeholderEmail.isValid('user@example.com'), isTrue);
    });
  });

  group('StakeholderListFilter', () {
    test('filters by status and sorts invitedAt descending', () {
      final all = [
        _entity(id: '1', email: 'a@x.com', status: StakeholderStatus.pending),
        _entity(id: '2', email: 'b@x.com', status: StakeholderStatus.accepted),
        _entity(id: '3', email: 'c@x.com', status: StakeholderStatus.pending),
      ];

      final pending = StakeholderListFilter.byStatus(
        all,
        StakeholderStatus.pending,
      );
      expect(pending, hasLength(2));
      expect(pending.every((s) => s.status == StakeholderStatus.pending), true);
      expect(
        pending.first.invitedAt.isAfter(pending.last.invitedAt) ||
            pending.first.invitedAt.isAtSameMomentAs(pending.last.invitedAt),
        isTrue,
      );
    });
  });

  group('InviteStakeholdersUseCase', () {
    late _RecordingStakeholderRepository repo;
    late InviteStakeholdersUseCase useCase;

    setUp(() {
      repo = _RecordingStakeholderRepository();
      useCase = InviteStakeholdersUseCase(repo);
    });

    test('passes deduped normalized emails to repository', () async {
      await useCase(
        workspaceId: 'ws1',
        workspaceName: 'Alpha',
        invitedByUid: 'uid',
        emails: ['A@b.com', 'a@b.com', 'c@d.com'],
      );

      expect(repo.lastInviteEmails, ['a@b.com', 'c@d.com']);
    });

    test('throws when any email is invalid', () async {
      await expectLater(
        useCase(
          workspaceId: 'ws1',
          workspaceName: 'Alpha',
          invitedByUid: 'uid',
          emails: ['good@example.com', 'bad'],
        ),
        throwsA(isA<InvalidStakeholderEmailsException>()),
      );
      expect(repo.lastInviteEmails, isNull);
    });

    test('throws on self-invite and duplicates', () async {
      await expectLater(
        useCase(
          workspaceId: 'ws1',
          workspaceName: 'Alpha',
          invitedByUid: 'uid',
          emails: ['admin@co.com'],
          inviterEmail: 'admin@co.com',
          existingStakeholders: const [],
        ),
        throwsA(isA<StakeholderSelfInviteException>()),
      );

      await expectLater(
        useCase(
          workspaceId: 'ws1',
          workspaceName: 'Alpha',
          invitedByUid: 'uid',
          emails: ['a@x.com'],
          inviterEmail: 'other@co.com',
          existingStakeholders: [
            _entity(
              id: '1',
              email: 'a@x.com',
              status: StakeholderStatus.pending,
            ),
          ],
        ),
        throwsA(isA<DuplicateStakeholderEmailsException>()),
      );
    });
  });

  group('ReinviteStakeholderUseCase', () {
    test('rejects non-rejected stakeholders', () async {
      final repo = _RecordingStakeholderRepository();
      final useCase = ReinviteStakeholderUseCase(repo);

      await expectLater(
        useCase(
          workspaceId: 'ws1',
          stakeholder: _entity(
            id: 's1',
            email: 'a@x.com',
            status: StakeholderStatus.pending,
          ),
        ),
        throwsA(isA<ReinviteStakeholderNotRejectedException>()),
      );
    });

    test('delegates for rejected stakeholders', () async {
      final repo = _RecordingStakeholderRepository();
      final useCase = ReinviteStakeholderUseCase(repo);

      await useCase(
        workspaceId: 'ws1',
        stakeholder: _entity(
          id: 's9',
          email: 'a@x.com',
          status: StakeholderStatus.rejected,
        ),
      );

      expect(repo.lastReinviteId, 's9');
    });

    test('resend pending respects cooldown', () async {
      final repo = _RecordingStakeholderRepository();
      final useCase = ReinviteStakeholderUseCase(repo);
      final recent = DateTime.now().subtract(const Duration(minutes: 1));

      await expectLater(
        useCase.resendPending(
          workspaceId: 'ws1',
          stakeholder: _entity(
            id: 'p1',
            email: 'a@x.com',
            status: StakeholderStatus.pending,
            lastNotifiedAt: recent,
          ),
        ),
        throwsA(isA<StakeholderResendCooldownException>()),
      );
      expect(repo.lastResendId, isNull);
    });

    test('resend pending delegates after cooldown', () async {
      final repo = _RecordingStakeholderRepository();
      final useCase = ReinviteStakeholderUseCase(repo);
      final old = DateTime.now().subtract(const Duration(minutes: 10));

      await useCase.resendPending(
        workspaceId: 'ws1',
        stakeholder: _entity(
          id: 'p2',
          email: 'a@x.com',
          status: StakeholderStatus.pending,
          lastNotifiedAt: old,
        ),
      );

      expect(repo.lastResendId, 'p2');
    });

    test('remove only applies to accepted stakeholders', () async {
      final repo = _RecordingStakeholderRepository();
      final useCase = ReinviteStakeholderUseCase(repo);

      await expectLater(
        useCase.removeAccepted(
          workspaceId: 'ws1',
          stakeholder: _entity(
            id: 'p1',
            email: 'a@x.com',
            status: StakeholderStatus.pending,
          ),
        ),
        throwsA(isA<RemoveStakeholderNotAcceptedException>()),
      );

      await useCase.removeAccepted(
        workspaceId: 'ws1',
        stakeholder: _entity(
          id: 'a1',
          email: 'a@x.com',
          status: StakeholderStatus.accepted,
        ),
      );
      expect(repo.lastRevokeId, 'a1');
    });

    test('revoke only applies to pending', () async {
      final repo = _RecordingStakeholderRepository();
      final useCase = ReinviteStakeholderUseCase(repo);

      await expectLater(
        useCase.revokePending(
          workspaceId: 'ws1',
          stakeholder: _entity(
            id: 'a1',
            email: 'a@x.com',
            status: StakeholderStatus.accepted,
          ),
        ),
        throwsA(isA<RevokeStakeholderNotPendingException>()),
      );

      await useCase.revokePending(
        workspaceId: 'ws1',
        stakeholder: _entity(
          id: 'p3',
          email: 'a@x.com',
          status: StakeholderStatus.pending,
        ),
      );
      expect(repo.lastRevokeId, 'p3');
    });
  });
}
