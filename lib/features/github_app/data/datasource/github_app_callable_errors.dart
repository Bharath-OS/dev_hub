import 'package:cloud_functions/cloud_functions.dart';

/// Turns Cloud Functions errors into short, actionable copy for the GitHub App UI.
///
/// Prefer stable code-based copy over raw Firebase / stack dump messages.
String mapGitHubAppCallableError(FirebaseFunctionsException error) {
  switch (error.code) {
    case 'permission-denied':
      return 'Only workspace admins can connect the GitHub App.';
    case 'unauthenticated':
      return 'Sign in again, then retry.';
    case 'failed-precondition':
      return 'Dev Hub GitHub App is not installed on this organization yet. '
          'Install it on GitHub, then tap Refresh status.';
    case 'unavailable':
      return 'GitHub is temporarily unavailable. Try again in a moment.';
    case 'not-found':
      return 'Workspace not found.';
    default:
      final message = error.message?.trim();
      if (message != null &&
          message.isNotEmpty &&
          !_looksLikeRawFirebaseMessage(message)) {
        return message;
      }
      return 'Could not complete that GitHub App action. Try again.';
  }
}

bool _looksLikeRawFirebaseMessage(String message) {
  final lower = message.toLowerCase();
  return lower.contains('firebase') ||
      lower.contains('cloud_functions') ||
      lower.contains('firebasefunctions') ||
      lower.contains('exception') ||
      lower.contains('stack') ||
      message.length > 180;
}
