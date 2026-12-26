import 'package:dev_hub/features/auth/domain/github_auth_failure_messages.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('githubAuthFailureMessage', () {
    test('maps account-exists-with-different-credential', () {
      expect(
        githubAuthFailureMessage(
          FirebaseAuthException(code: 'account-exists-with-different-credential'),
        ),
        contains('already exists'),
      );
    });

    test('maps sign-in cancellation codes', () {
      for (final code in [
        'popup-closed-by-user',
        'web-context-cancelled',
        'cancelled',
      ]) {
        expect(
          githubAuthFailureMessage(FirebaseAuthException(code: code)),
          contains('cancelled'),
        );
      }
    });

    test('maps network failures', () {
      expect(
        githubAuthFailureMessage(
          FirebaseAuthException(code: 'network-request-failed'),
        ),
        contains('Network'),
      );
    });

    test('falls back to message for unknown errors', () {
      expect(
        githubAuthFailureMessage(Exception('something broke')),
        contains('something broke'),
      );
    });
  });
}