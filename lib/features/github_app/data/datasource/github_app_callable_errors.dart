import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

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
      if (message != null && message.isNotEmpty) {
        debugPrint('GitHub App callable error [${error.code}]: $message');
      } else {
        debugPrint('GitHub App callable error [${error.code}]');
      }
      // Never surface raw server / INTERNAL text to users.
      return 'Could not complete that GitHub App action. Try again.';
  }
}
