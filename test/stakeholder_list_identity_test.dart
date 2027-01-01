import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_profile.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_list_identity.dart';
import 'package:flutter_test/flutter_test.dart';

StakeholderEntity _stakeholder({
  required StakeholderStatus status,
  String email = 'pat@example.com',
  String? linkedAuthUid = 'google-uid',
}) {
  return StakeholderEntity(
    id: 'stk-1',
    email: email,
    status: status,
    inviteToken: 'tok',
    workspaceName: 'Demo',
    invitedBy: 'admin',
    invitedAt: DateTime.utc(2026, 1, 1),
    linkedAuthUid: linkedAuthUid,
  );
}

const _profile = StakeholderProfile(
  displayName: 'Pat Google',
  photoUrl: 'https://example.com/pat.png',
);

void main() {
  test('pending invites show only the email', () {
    final identity = StakeholderListIdentity.from(
      stakeholder: _stakeholder(status: StakeholderStatus.pending),
      profile: _profile,
    );

    expect(identity.title, 'pat@example.com');
    expect(identity.subtitle, isNull);
    expect(identity.photoUrl, isNull);
    expect(identity.showAvatar, isFalse);
  });

  test('accepted stakeholders show the Google name and profile picture', () {
    final identity = StakeholderListIdentity.from(
      stakeholder: _stakeholder(status: StakeholderStatus.accepted),
      profile: _profile,
    );

    expect(identity.title, 'Pat Google');
    expect(identity.photoUrl, 'https://example.com/pat.png');
    expect(identity.showAvatar, isTrue);
  });

  test('rejected stakeholders show name, profile picture, and email', () {
    final identity = StakeholderListIdentity.from(
      stakeholder: _stakeholder(status: StakeholderStatus.rejected),
      profile: _profile,
    );

    expect(identity.title, 'Pat Google');
    expect(identity.subtitle, 'pat@example.com');
    expect(identity.photoUrl, 'https://example.com/pat.png');
    expect(identity.showAvatar, isTrue);
  });

  test('accepted stakeholders without a profile fall back to email', () {
    final identity = StakeholderListIdentity.from(
      stakeholder: _stakeholder(
        status: StakeholderStatus.accepted,
        linkedAuthUid: null,
      ),
      profile: null,
    );

    expect(identity.title, 'pat@example.com');
    expect(identity.showAvatar, isTrue);
    expect(identity.photoUrl, isNull);
  });

  test('blank Google names fall back to the email', () {
    final identity = StakeholderListIdentity.from(
      stakeholder: _stakeholder(status: StakeholderStatus.accepted),
      profile: const StakeholderProfile(displayName: '  ', photoUrl: ''),
    );

    expect(identity.title, 'pat@example.com');
    expect(identity.photoUrl, isNull);
  });
}
