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
      expect(message, kGenericFailureMessage);
    });

    test('maps unrecognized raw text to generic fallback', () {
      expect(
        failureMessage(Exception('weird internal id: abc-123-xyz')),
        kGenericFailureMessage,
      );
      expect(
        failureMessage(
          Failure('[cloud_firestore/unknown] Mysterious backend code'),
        ),
        kGenericFailureMessage,
      );
      expect(
        failureMessage(Exception('Firebase internal error while writing')),
        ServerFailure().message,
      );
    });

    test('unrecognized plain strings map to generic (no raw dumps)', () {
      const copy =
          'Dev Hub GitHub App is not installed on this organization yet.';
      expect(failureMessage(copy), kGenericFailureMessage);
      expect(failureMessage(Failure(copy)), kGenericFailureMessage);
      // Callers must wrap intentional product copy in a trusted Failure type.
      expect(
        failureMessage(ValidationFailure(copy)),
        copy,
      );
    });

    test('hides stakeholder exceptions that embed document ids', () {
      expect(
        failureMessage(
          Exception('Only pending invites can be resent (id: stk-denied)'),
        ),
        kGenericFailureMessage,
      );
    });

    test('uses custom fallback when null', () {
      expect(failureMessage(null, fallback: 'Nope'), 'Nope');
    });

    test('keeps short AuthFailure and OfflineSyncFailure messages', () {
      expect(
        failureMessage(AuthFailure('GitHub sign-in was cancelled.')),
        'GitHub sign-in was cancelled.',
      );
      expect(
        failureMessage(OfflineSyncFailure()),
        contains('sync when you'),
      );
    });
  });

  group('isOfflineSyncError', () {
    test('true for OfflineSyncFailure and unavailable Firebase codes', () {
      expect(isOfflineSyncError(OfflineSyncFailure()), isTrue);
      expect(
        isOfflineSyncError(
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
        ),
        isTrue,
      );
      expect(
        isOfflineSyncError(
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'deadline-exceeded',
          ),
        ),
        isTrue,
      );
    });

    test('false for permission and generic errors', () {
      expect(isOfflineSyncError(PermissionFailure()), isFalse);
      expect(isOfflineSyncError(Exception('boom')), isFalse);
    });
  });
}
