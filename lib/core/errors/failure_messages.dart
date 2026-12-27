import 'package:dev_hub/core/errors/failures.dart';
import 'package:firebase_core/firebase_core.dart';

/// Maps [Failure]s and platform errors to short, human-readable copy.
/// Never returns stack traces or raw exception dumps.
String failureMessage(
  Object? error, {
  String fallback = 'Something went wrong. Please try again.',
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
    final message = error.message.trim();
    if (message.isNotEmpty && !_looksLikeStackOrDump(message)) {
      return message;
    }
    return fallback;
  }

  if (error is FirebaseException) {
    return _messageFromFirebaseCode(error.code) ??
        _safeDetail(error.message) ??
        fallback;
  }

  final raw = error.toString();
  final mapped = _messageFromRaw(raw);
  if (mapped != null) return mapped;

  final cleaned = raw
      .replaceFirst(RegExp(r'^Exception:\s*'), '')
      .replaceFirst(RegExp(r'^Error:\s*'), '')
      .trim();
  if (cleaned.isNotEmpty && !_looksLikeStackOrDump(cleaned)) {
    return cleaned;
  }
  return fallback;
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
  if (lower.contains('socketexception') ||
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
  if (lower.contains('internal') ||
      lower.contains('server error') ||
      lower.contains('500') ||
      lower.contains('502') ||
      lower.contains('503')) {
    return ServerFailure().message;
  }
  return null;
}

String? _safeDetail(String? message) {
  if (message == null) return null;
  final trimmed = message.trim();
  if (trimmed.isEmpty || _looksLikeStackOrDump(trimmed)) return null;
  return trimmed;
}

bool _looksLikeStackOrDump(String value) {
  return value.contains('\n#') ||
      value.contains('StackTrace') ||
      value.contains('package:') ||
      value.length > 280;
}
