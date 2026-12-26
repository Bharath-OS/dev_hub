import 'package:firebase_auth/firebase_auth.dart';

/// User-visible copy for GitHub sign-in failures (Firebase Auth wrappers).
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
        final message = error.message?.trim();
        if (message != null && message.isNotEmpty) {
          return message;
        }
        return 'GitHub sign-in failed (${error.code}). Please try again.';
    }
  }

  return error.toString().replaceFirst('Exception: ', '');
}
