import 'package:dev_hub/core/errors/failures.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

const kGenericFailureMessage = 'Something went wrong. Please try again.';

/// True for offline write timeouts / unavailable network so optimistic UI can
/// keep the local value and snackbars can prefer the "will sync" copy.
bool isOfflineSyncError(Object? error) {
  if (error is OfflineSyncFailure) return true;
  if (error is FirebaseException) {
    switch (error.code) {
      case 'unavailable':
      case 'deadline-exceeded':
      case 'network-request-failed':
        return true;
    }
  }
  final mapped = failureMessage(error);
  return mapped == OfflineSyncFailure().message;
}

/// Maps [Failure]s and platform errors to short, human-readable copy.
/// Never returns stack traces, Firebase dumps, or unrecognized raw text.
///
/// Compatible with PR #65 error-feedback helpers (same entrypoint + fallback).
String failureMessage(
  Object? error, {
  String fallback = kGenericFailureMessage,
}) {
  if (error == null) return fallback;

  if (error is Failure) {
    if (_isTrustedFailure(error)) {
      final message = error.message.trim();
      return message.isEmpty ? fallback : message;
    }

    final mapped = _messageFromRaw(error.message);
    if (mapped != null) return mapped;

    _logUnmapped(error);
    return fallback;
  }

  if (error is FirebaseException) {
    return _messageFromFirebaseCode(error.code) ?? fallback;
  }

  final raw = error is String ? error : error.toString();
  final mapped = _messageFromRaw(raw);
  if (mapped != null) return mapped;

  _logUnmapped(error);
  return fallback;
}

bool _isTrustedFailure(Failure error) {
  return error is NetworkFailure ||
      error is OfflineSyncFailure ||
      error is PermissionFailure ||
      error is NotFoundFailure ||
      error is ServerFailure ||
      error is PaymentCancelledFailure ||
      error is PaymentFailure ||
      error is ValidationFailure ||
      error is AuthFailure ||
      error is ProfileFailure;
}

void _logUnmapped(Object error) {
  debugPrint('Unmapped app error (hidden from user): $error');
}

String? _messageFromFirebaseCode(String code) {
  switch (code) {
    case 'unavailable':
    case 'network-request-failed':
    case 'deadline-exceeded':
      return NetworkFailure().message;
    case 'permission-denied':
    case 'unauthenticated':
      return PermissionFailure().message;
    case 'not-found':
      return NotFoundFailure().message;
    case 'aborted':
    case 'cancelled':
      return 'The request was cancelled. Please try again.';
    case 'resource-exhausted':
    case 'too-many-requests':
      return 'Too many requests. Please wait a moment and try again.';
    case 'invalid-argument':
    case 'failed-precondition':
      return ValidationFailure(
        'That request was invalid. Please check and try again.',
      ).message;
    case 'internal':
    case 'unknown':
    case 'data-loss':
      return ServerFailure().message;
    default:
      return null;
  }
}

String? _messageFromRaw(String raw) {
  final lower = raw.toLowerCase();
  if (lower.contains('timeout') ||
      lower.contains('timed out') ||
      lower.contains('socketexception') ||
      lower.contains('network') ||
      lower.contains('offline') ||
      lower.contains('failed host lookup') ||
      lower.contains('connection refused') ||
      lower.contains('network-request-failed') ||
      lower.contains('unavailable')) {
    if (lower.contains('sync when') || lower.contains("you're offline")) {
      return OfflineSyncFailure().message;
    }
    return NetworkFailure().message;
  }
  if (lower.contains('permission-denied') ||
      lower.contains('permission_denied') ||
      lower.contains('permission denied') ||
      lower.contains('unauthenticated') ||
      lower.contains('missing or insufficient permissions')) {
    return PermissionFailure().message;
  }
  if (lower.contains('not-found') ||
      lower.contains('not_found') ||
      lower.contains('was not found') ||
      lower.contains('no document to update')) {
    return NotFoundFailure().message;
  }
  if (lower.contains('payment') &&
      (lower.contains('cancel') || lower.contains('dismiss'))) {
    return PaymentCancelledFailure().message;
  }
  if (lower.contains('payment') &&
      (lower.contains('fail') || lower.contains('error'))) {
    return PaymentFailure().message;
  }
  if (lower.contains('internal error') ||
      lower.contains('internal-error') ||
      RegExp(r'\[cloud_[a-z]+/internal\]').hasMatch(lower) ||
      lower.contains('server error') ||
      RegExp(r'\b50[023]\b').hasMatch(lower)) {
    return ServerFailure().message;
  }
  return null;
}
