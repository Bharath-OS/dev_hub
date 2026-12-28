import 'package:dev_hub/features/stakeholders/data/datasource/stakeholder_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('revokeStakeholderInviteSteps', () {
    test('deletes invite then delivery; succeeds when delivery fails', () async {
      var inviteDeleted = false;
      var deliveryDeleted = false;
      Object? loggedError;

      await revokeStakeholderInviteSteps(
        deleteInvite: () async {
          inviteDeleted = true;
        },
        deleteDeliveryRecord: () async {
          deliveryDeleted = true;
          throw Exception('permission-denied');
        },
        onDeliveryDeleteFailed: (e, _) {
          loggedError = e;
        },
      );

      expect(inviteDeleted, isTrue);
      expect(deliveryDeleted, isTrue);
      expect(loggedError, isA<Exception>());
      expect(loggedError.toString(), contains('permission-denied'));
    });

    test('does not attempt delivery delete when invite delete fails', () async {
      var deliveryCalls = 0;

      await expectLater(
        () => revokeStakeholderInviteSteps(
          deleteInvite: () async {
            throw Exception('invite failed');
          },
          deleteDeliveryRecord: () async {
            deliveryCalls++;
          },
        ),
        throwsA(isA<Exception>()),
      );
      expect(deliveryCalls, 0);
    });

    test('clears delivery when both succeed', () async {
      var inviteDeleted = false;
      var deliveryDeleted = false;

      await revokeStakeholderInviteSteps(
        deleteInvite: () async {
          inviteDeleted = true;
        },
        deleteDeliveryRecord: () async {
          deliveryDeleted = true;
        },
      );

      expect(inviteDeleted, isTrue);
      expect(deliveryDeleted, isTrue);
    });
  });
}
