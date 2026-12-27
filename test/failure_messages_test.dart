import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('failureMessage', () {
    test('maps typed network failure', () {
      expect(failureMessage(NetworkFailure()), contains('offline'));
    });

    test('maps typed permission failure', () {
      expect(failureMessage(PermissionFailure()), contains('permission'));
    });

    test('maps typed not-found failure', () {
      expect(failureMessage(NotFoundFailure()), contains('not be found'));
    });

    test('maps typed server failure', () {
      expect(failureMessage(ServerFailure()), contains('server'));
    });

    test('maps payment cancelled and failed', () {
      expect(failureMessage(PaymentCancelledFailure()), contains('cancelled'));
      expect(failureMessage(PaymentFailure()), contains('Payment failed'));
    });

    test('maps FirebaseException codes without dumping details', () {
      expect(
        failureMessage(
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
        ),
        contains('permission'),
      );
      expect(
        failureMessage(
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
        ),
        contains('offline'),
      );
      expect(
        failureMessage(
          FirebaseException(plugin: 'cloud_firestore', code: 'not-found'),
        ),
        contains('not be found'),
      );
    });

    test('maps raw permission / network strings from Failure.message', () {
      expect(
        failureMessage(
          Failure('PERMISSION_DENIED: Missing or insufficient permissions.'),
        ),
        contains('permission'),
      );
      expect(
        failureMessage(Failure('SocketException: Failed host lookup')),
        contains('offline'),
      );
    });

    test('does not return stack-like dumps', () {
      final message = failureMessage(
        Exception('boom\n#0      Foo.bar (package:dev_hub/x.dart:1:1)'),
      );
      expect(message, isNot(contains('package:')));
      expect(message, 'Something went wrong. Please try again.');
    });

    test('uses custom fallback when null', () {
      expect(failureMessage(null, fallback: 'Nope'), 'Nope');
    });

    test('keeps short AuthFailure messages', () {
      expect(
        failureMessage(AuthFailure('GitHub sign-in was cancelled.')),
        'GitHub sign-in was cancelled.',
      );
    });
  });
}
