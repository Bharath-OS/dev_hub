import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Generic copy when GitHub sign-in fails for an unknown reason.
const kGitHubSignInGenericMessage =
    'Sign-in failed. Please try again.';

/// Generic copy when logout fails unexpectedly.
const kAuthLogoutGenericMessage =
    'Sign-out failed. Please try again.';

/// User-visible copy for GitHub sign-in failures (Firebase Auth wrappers).
///
/// Only known codes return curated text. Unknown / unexpected errors map to
/// [kGitHubSignInGenericMessage]; raw details go to the debug log only.
String githubAuthFailureMessage(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'account-exists-with-different-credential':
        return 'An account already exists with the same email but a different '
            'sign-in method. Use the provider you originally signed up with, '
            'or link GitHub in your account settings.';
      case 'popup-closed-by-user':
      case 'web-context-cancelled':
      case 'cancelled':
        return 'GitHub sign-in was cancelled. Tap Continue with GitHub to try again.';
      case 'network-request-failed':
        return 'Network error while signing in. Check your connection and try again.';
      case 'too-many-requests':
        return 'Too many sign-in attempts. Please wait a moment and try again.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support if you need help.';
      default:
        _logAuthRaw(error);
        return kGitHubSignInGenericMessage;
    }
  }

  _logAuthRaw(error);
  return kGitHubSignInGenericMessage;
}

/// User-visible copy for logout failures — never returns raw exception text.
String authLogoutFailureMessage(Object error) {
  _logAuthRaw(error);
  return kAuthLogoutGenericMessage;
}

void _logAuthRaw(Object error) {
  debugPrint('Unmapped auth error (hidden from user): $error');
}
