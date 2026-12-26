import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_validation.dart';
import 'package:flutter_test/flutter_test.dart';

StakeholderEntity _stakeholder(String email, StakeholderStatus status) {
  return StakeholderEntity(
    id: email,
    email: email,
    status: status,
    inviteToken: 't',
    workspaceName: 'WS',
    invitedBy: 'uid',
    invitedAt: DateTime(2026, 1, 1),
  );
}

void main() {
  group('StakeholderInviteValidation', () {
    test('findDuplicates is case insensitive', () {
      final dupes = StakeholderInviteValidation.findDuplicates(
        normalizedEmails: ['a@b.com'],
        existing: [_stakeholder('A@B.COM', StakeholderStatus.pending)],
      );
      expect(dupes, ['a@b.com']);
    });

    test('throws on self invite', () {
      expect(
        () => StakeholderInviteValidation.ensureInvitable(
          normalizedEmails: ['me@co.com'],
          existing: const [],
          inviterEmail: ' Me@Co.COM ',
        ),
        throwsA(isA<StakeholderSelfInviteException>()),
      );
    });

    test('throws on duplicate pending or accepted', () {
      expect(
        () => StakeholderInviteValidation.ensureInvitable(
          normalizedEmails: ['x@y.com', 'new@z.com'],
          existing: [
            _stakeholder('x@y.com', StakeholderStatus.accepted),
          ],
          inviterEmail: 'admin@co.com',
        ),
        throwsA(isA<DuplicateStakeholderEmailsException>()),
      );
    });
  });
}