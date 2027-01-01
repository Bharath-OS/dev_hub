import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/subscription/domain/payments_messages.dart';
import 'package:flutter/foundation.dart';

/// Friendly copy when checkout cannot start for an unknown reason.
const kCheckoutStartFailedMessage =
    "Couldn't start checkout. Please try again.";

/// Friendly copy when payment verification cannot confirm yet.
const kCheckoutVerifyPendingMessage =
    "We couldn't confirm your payment yet. If you were charged, it will activate shortly.";

/// Friendly copy for Razorpay network failures at the gateway.
const kRazorpayNetworkMessage =
    'Network error during payment. Check your connection and try again.';

/// Maps `createRazorpaySubscription` / checkout prepare CF errors by code.
String mapCheckoutFunctionsError(FirebaseFunctionsException error) {
  _log('checkout', error);
  switch (error.code) {
    case 'failed-precondition':
      final message = error.message?.trim() ?? '';
      if (message == 'You are already on Pro' ||
          message.startsWith('A payment is still pending')) {
        return message;
      }
      return kPaymentsUnavailableMessage;
    case 'invalid-argument':
      return 'That subscription plan is not available. Please try again.';
    case 'unauthenticated':
      return 'Sign in to continue checkout.';
    case 'resource-exhausted':
    case 'unavailable':
      return kRazorpayNetworkMessage;
    default:
      return kCheckoutStartFailedMessage;
  }
}

/// Maps `verifyRazorpaySubscription` CF errors by code.
String mapVerifyFunctionsError(FirebaseFunctionsException error) {
  _log('verify', error);
  switch (error.code) {
    case 'failed-precondition':
      return kPaymentsUnavailableMessage;
    case 'unauthenticated':
      return 'Sign in to verify your payment.';
    case 'unavailable':
    case 'deadline-exceeded':
      return kRazorpayNetworkMessage;
    default:
      return kCheckoutVerifyPendingMessage;
  }
}

/// Maps Razorpay native/web gateway errors by [code] (never returns [rawMessage]).
String mapRazorpayGatewayError({int? code, String? rawMessage}) {
  if (rawMessage != null && rawMessage.isNotEmpty) {
    debugPrint(
      'Unmapped Razorpay gateway error (hidden from user): '
      'code=$code message=$rawMessage',
    );
  }
  // Razorpay Android/iOS: 2 == PAYMENT_CANCELLED; 0 == NETWORK_ERROR.
  switch (code) {
    case 2:
      return PaymentCancelledCopy.message;
    case 0:
      return kRazorpayNetworkMessage;
  }
  // Web / unknown-code paths: classify from signals only, never echo raw text.
  final lower = (rawMessage ?? '').toLowerCase();
  if (lower.contains('cancel') ||
      lower.contains('dismiss') ||
      lower.contains('closed')) {
    return PaymentCancelledCopy.message;
  }
  if (lower.contains('network') ||
      lower.contains('timeout') ||
      lower.contains('offline') ||
      lower.contains('connection')) {
    return kRazorpayNetworkMessage;
  }
  return PaymentFailedCopy.message;
}

/// Stable copy holders so tests can assert without importing failures.dart.
abstract final class PaymentCancelledCopy {
  static const message = 'Payment was cancelled.';
}

abstract final class PaymentFailedCopy {
  static const message = 'Payment failed. Please try again.';
}

void _log(String kind, FirebaseFunctionsException error) {
  debugPrint(
    'Unmapped payments $kind error (hidden from user): '
    '${error.code} ${error.message}',
  );
}
