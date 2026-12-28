import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/errors/failures.dart';

/// Friendly GitHub App copy mapped strictly by Cloud Functions [error] code.
/// Never returns the callable's raw `message` (may contain internal detail).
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
    case 'deadline-exceeded':
    case 'network-request-failed':
      return NetworkFailure().message;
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

/// User-facing GitHub App error text for UI surfaces.
///
/// Prefers code-based [mapGitHubAppCallableError] mapping; never surfaces
/// exception dumps or unrecognized callable payloads.
String githubAppErrorMessage(
  Object? error, {
  String fallback = 'Could not complete that GitHub App action. Try again.',
}) {
  if (error is FirebaseFunctionsException) {
    return mapGitHubAppCallableError(error);
  }

  final raw = error is Failure
      ? error.message
      : (error is String ? error : error?.toString() ?? '');
  final lower = raw.toLowerCase();

  const codes = <String>[
    'permission-denied',
    'unauthenticated',
    'failed-precondition',
    'unavailable',
    'not-found',
    'deadline-exceeded',
    'network-request-failed',
  ];
  for (final code in codes) {
    if (lower.contains(code)) {
      return mapGitHubAppCallableError(
        FirebaseFunctionsException(code: code, message: ''),
      );
    }
  }

  // Already-friendly copy produced by our mapper / datasource.
  const known = <String>[
    'Only workspace admins can connect the GitHub App.',
    'Sign in again, then retry.',
    'Dev Hub GitHub App is not installed on this organization yet. '
        'Install it on GitHub, then tap Refresh status.',
    'GitHub is temporarily unavailable. Try again in a moment.',
    'Workspace not found.',
    'Could not start GitHub App installation.',
    'Could not start GitHub App installation. Try again.',
    'Could not refresh GitHub App status. Try again.',
    'Could not sync this team with GitHub. Try again.',
    'Could not complete that GitHub App action. Try again.',
  ];
  final trimmed = raw.trim();
  if (known.contains(trimmed)) return trimmed;
  if (trimmed.startsWith('Dev Hub GitHub App is not installed')) {
    return mapGitHubAppCallableError(
      FirebaseFunctionsException(code: 'failed-precondition', message: ''),
    );
  }

  final mapped = failureMessage(error, fallback: fallback);
  if (mapped != kGenericFailureMessage) return mapped;
  return fallback;
}
