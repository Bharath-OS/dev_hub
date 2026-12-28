import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/subscription/domain/payments_error_messages.dart';
import 'package:dev_hub/features/subscription/domain/payments_messages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mapCheckoutFunctionsError', () {
    test('failed-precondition → payments unavailable', () {
      expect(
        mapCheckoutFunctionsError(
          FirebaseFunctionsException(
            code: 'failed-precondition',
            message: 'RAW payments dump',
          ),
        ),
        kPaymentsUnavailableMessage,
      );
    });

    test('unknown code → checkout generic (hides raw)', () {
      final mapped = mapCheckoutFunctionsError(
        FirebaseFunctionsException(
          code: 'internal',
          message: 'stack [secret-key]',
        ),
      );
      expect(mapped, kCheckoutStartFailedMessage);
      expect(mapped, isNot(contains('secret')));
    });
  });

  group('mapVerifyFunctionsError', () {
    test('unknown code → verify pending copy (hides raw)', () {
      final mapped = mapVerifyFunctionsError(
        FirebaseFunctionsException(
          code: 'internal',
          message: 'Could not verify subscription RAW',
        ),
      );
      expect(mapped, kCheckoutVerifyPendingMessage);
      expect(mapped, isNot(contains('RAW')));
    });
  });

  group('mapRazorpayGatewayError', () {
    test('code 2 → cancelled', () {
      expect(
        mapRazorpayGatewayError(code: 2, rawMessage: 'user closed RAW'),
        PaymentCancelledCopy.message,
      );
    });

    test('code 0 → network', () {
      expect(
        mapRazorpayGatewayError(code: 0, rawMessage: 'network RAW'),
        kRazorpayNetworkMessage,
      );
    });

    test('unknown → generic failure (hides raw)', () {
      final mapped = mapRazorpayGatewayError(
        code: 99,
        rawMessage: 'gateway dump [token]',
      );
      expect(mapped, PaymentFailedCopy.message);
      expect(mapped, isNot(contains('token')));
    });

    test('web cancel signal without code → cancelled', () {
      expect(
        mapRazorpayGatewayError(rawMessage: 'Payment cancelled by user'),
        PaymentCancelledCopy.message,
      );
    });
  });
}
