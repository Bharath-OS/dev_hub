import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:flutter/foundation.dart';

/// Generic copy when organization loading fails for an unknown reason.
const kOrgLoadGenericMessage =
    "Couldn't load your organizations. Please try again.";

const kOrgLoadRateLimitedMessage =
    'Too many requests. Please wait a moment and try again.';

const kOrgLoadUnauthorizedMessage =
    'Your GitHub session expired. Sign in again to continue.';

/// Maps org-loading failures to curated user copy (network / 401/403 /
/// rate-limit / generic). Raw Dio / exception text is never returned.
String orgLoadFailureMessage(Object? error) {
  if (error == null) return kOrgLoadGenericMessage;

  if (error is NetworkFailure || error is OfflineSyncFailure) {
    return NetworkFailure().message;
  }
  if (error is PermissionFailure) {
    return kOrgLoadUnauthorizedMessage;
  }
  if (error is ValidationFailure &&
      error.message.toLowerCase().contains('too many requests')) {
    return kOrgLoadRateLimitedMessage;
  }
  if (error is NotFoundFailure || error is ServerFailure) {
    // Still use the org-load generic so the snackbar matches the flow.
    return kOrgLoadGenericMessage;
  }

  if (error is Failure) {
    final mapped = failureMessage(error, fallback: kOrgLoadGenericMessage);
    if (mapped == NetworkFailure().message) return mapped;
    if (mapped == PermissionFailure().message) {
      return kOrgLoadUnauthorizedMessage;
    }
    if (mapped.toLowerCase().contains('too many')) {
      return kOrgLoadRateLimitedMessage;
    }
    if (mapped != kGenericFailureMessage && mapped != error.message) {
      // failureMessage remapped raw → known pattern
      if (mapped == NetworkFailure().message) return mapped;
    }
    final lower = error.message.toLowerCase();
    if (lower.contains('401') ||
        lower.contains('403') ||
        lower.contains('unauthorized') ||
        lower.contains('forbidden')) {
      return kOrgLoadUnauthorizedMessage;
    }
    if (lower.contains('429') || lower.contains('rate limit')) {
      return kOrgLoadRateLimitedMessage;
    }
    if (lower.contains('network') ||
        lower.contains('timeout') ||
        lower.contains('socket') ||
        lower.contains('offline') ||
        lower.contains('connection')) {
      return NetworkFailure().message;
    }
    debugPrint('Unmapped org-load error (hidden from user): $error');
    return kOrgLoadGenericMessage;
  }

  final mapped = failureMessage(error, fallback: kOrgLoadGenericMessage);
  if (mapped == NetworkFailure().message) return mapped;
  if (mapped == PermissionFailure().message) {
    return kOrgLoadUnauthorizedMessage;
  }
  debugPrint('Unmapped org-load error (hidden from user): $error');
  return kOrgLoadGenericMessage;
}
