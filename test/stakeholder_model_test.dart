import 'package:dev_hub/features/stakeholders/data/model/stakeholder_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses invitedBy when Firestore stores a map', () {
    final model = StakeholderModel.fromFirestore('s1', {
      'email': 'Client@Example.com',
      'status': 'pending',
      'inviteToken': 'token',
      'workspaceName': 'Demo',
      'invitedBy': {'firebaseUid': 'uid-1', 'displayName': 'Jordan'},
      'invitedAt': '2026-12-01T00:00:00.000Z',
    });

    expect(model.email, 'client@example.com');
    expect(model.invitedBy, 'Jordan');
  });

  test('parses invitedBy when older documents store a string', () {
    final model = StakeholderModel.fromFirestore('s2', {
      'email': 'client@example.com',
      'status': 'accepted',
      'inviteToken': 'token',
      'workspaceName': 'Demo',
      'invitedBy': 'uid-legacy',
      'invitedAt': '2026-12-01T00:00:00.000Z',
    });

    expect(model.invitedBy, 'uid-legacy');
  });
}
