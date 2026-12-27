import 'package:dev_hub/core/errors/failures.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

const kGenericFailureMessage = 'Something went wrong. Please try again.';

/// Maps [Failure]s and platform errors to short, human-readable copy.
/// Never returns stack traces, Firebase dumps, or unrecognized raw text.
String failureMessage(
  Object? error, {
  String fallback = kGenericFailureMessage,
}) {
  if (error == null) return fallback;

  if (error is Failure) {
    if (error is NetworkFailure ||
        error is PermissionFailure ||
        error is NotFoundFailure ||
        error is ServerFailure ||
        error is PaymentCancelledFailure ||
        error is PaymentFailure ||
        error is ValidationFailure) {
      final message = error.message.trim();
      return message.isEmpty ? fallback : message;
    }

    final mapped = _messageFromRaw(error.message);
    if (mapped != null) return mapped;

    if (_looksUserFacing(error.message)) {
      return error.message.trim();
    }

    _logUnmapped(error);
    return fallback;
  }

  if (error is FirebaseException) {
    return _messageFromFirebaseCode(error.code) ??
        (_looksUserFacing(error.message ?? '')
            ? error.message!.trim()
            : null) ??
        fallback;
  }

  final raw = error is String ? error : error.toString();
  final mapped = _messageFromRaw(raw);
  if (mapped != null) return mapped;

  // Plain strings from callables / AsyncError often already carry product copy.
  if (_looksUserFacing(raw)) {
    return raw.trim();
  }

  _logUnmapped(error);
  return fallback;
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

bool _looksUserFacing(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return false;
  if (_looksLikeStackOrDump(trimmed)) return false;
  if (RegExp(r'\[cloud_[a-z]+/[^\]]+\]').hasMatch(trimmed)) return false;
  if (RegExp(r'\bException\b|\bError:\b|Instance of ').hasMatch(trimmed)) {
    return false;
  }
  if (trimmed.contains('id:') && RegExp(r'\bid:\s*\S+').hasMatch(trimmed)) {
    // Stakeholder exceptions that embed document ids.
    if (trimmed.toLowerCase().contains('stakeholder') ||
        trimmed.toLowerCase().contains('invite')) {
      return false;
    }
  }
  return true;
}

bool _looksLikeStackOrDump(String value) {
  return value.contains('\n#') ||
      value.contains('StackTrace') ||
      value.contains('package:') ||
      value.length > 280;
}
