import 'package:dev_hub/features/auth/domain/github_auth_failure_messages.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('githubAuthFailureMessage', () {
    test('maps known cancellation code to curated copy', () {
      expect(
        githubAuthFailureMessage(
          FirebaseAuthException(code: 'popup-closed-by-user'),
        ),
        'GitHub sign-in was cancelled. Tap Continue with GitHub to try again.',
      );
    });

    test('maps account-exists-with-different-credential', () {
      expect(
        githubAuthFailureMessage(
          FirebaseAuthException(
            code: 'account-exists-with-different-credential',
          ),
        ),
        'This email is already used by another sign-in method. '
        'GitHub sign-in could not create a separate app account.',
      );
    });

    test('maps network failures', () {
      expect(
        githubAuthFailureMessage(
          FirebaseAuthException(code: 'network-request-failed'),
        ),
        contains('Network'),
      );
    });

    test('unknown Firebase Auth code maps to generic (hides raw message)', () {
      final mapped = githubAuthFailureMessage(
        FirebaseAuthException(
          code: 'internal-error',
          message: 'RAW_FIREBASE_DUMP xyz-secret-123',
        ),
      );
      expect(mapped, kGitHubSignInGenericMessage);
      expect(mapped, isNot(contains('RAW_FIREBASE_DUMP')));
      expect(mapped, isNot(contains('xyz-secret')));
    });

    test('non-Firebase exception maps to generic (hides raw text)', () {
      final mapped = githubAuthFailureMessage(
        Exception('socket hung up [token=abc]'),
      );
      expect(mapped, kGitHubSignInGenericMessage);
      expect(mapped, isNot(contains('socket hung up')));
      expect(mapped, isNot(contains('token=abc')));
    });
  });

  group('authLogoutFailureMessage', () {
    test('never returns raw exception text', () {
      final mapped = authLogoutFailureMessage(
        Exception('platform channel dump'),
      );
      expect(mapped, kAuthLogoutGenericMessage);
      expect(mapped, isNot(contains('platform channel')));
    });
  });
}
