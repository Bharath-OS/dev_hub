import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/subscription/data/razorpay_checkout_prepare.dart';
import 'package:dev_hub/features/subscription/data/razorpay_config.dart';
import 'package:dev_hub/features/subscription/domain/payments_error_messages.dart';
import 'package:dev_hub/features/subscription/domain/payments_messages.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/subscription_test_doubles.dart';

void main() {
  late MockSubscriptionCallableDatasource callable;

  setUp(() {
    callable = MockSubscriptionCallableDatasource();
  });

  test('uses server keyId when dart-define is empty', () async {
    expect(RazorpayConfig.keyId, isEmpty);

    when(
      () => callable.createRazorpaySubscription(planId: 'plan_monthly'),
    ).thenAnswer(
      (_) async => {
        'configured': true,
        'subscriptionId': 'sub_server',
        'keyId': 'rzp_live_from_server',
        'planId': 'plan_monthly',
      },
    );

    final result = await prepareRazorpayCheckout(
      callable,
      planId: 'plan_monthly',
      customerContact: '+919876543210',
    );

    expect(result.isRight(), isTrue);
    result.fold((_) => fail('expected checkout request'), (request) {
      expect(request.subscriptionId, 'sub_server');
      expect(request.keyId, 'rzp_live_from_server');
      expect(request.planId, 'plan_monthly');
      expect(request.customerContact, '+919876543210');
    });
  });

  test('maps configured:false to friendly unavailable message', () async {
    when(
      () => callable.createRazorpaySubscription(planId: 'plan_monthly'),
    ).thenAnswer(
      (_) async => {
        'configured': false,
        'message': 'Payments not configured yet',
      },
    );

    final result = await prepareRazorpayCheckout(
      callable,
      planId: 'plan_monthly',
      customerContact: '+919876543210',
    );

    expect(result.getLeft().toNullable(), kPaymentsUnavailableMessage);
  });

  test('maps failed-precondition to friendly unavailable message', () async {
    when(
      () => callable.createRazorpaySubscription(planId: 'plan_monthly'),
    ).thenThrow(
      FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Payments not configured yet',
        details: null,
      ),
    );

    final result = await prepareRazorpayCheckout(
      callable,
      planId: 'plan_monthly',
      customerContact: '+919876543210',
    );

    expect(result.getLeft().toNullable(), kPaymentsUnavailableMessage);
  });

  test(
    'returns friendly message when keyId missing from server and dart-define',
    () async {
      expect(RazorpayConfig.keyId, isEmpty);

      when(
        () => callable.createRazorpaySubscription(planId: 'plan_monthly'),
      ).thenAnswer(
        (_) async => {
          'configured': true,
          'subscriptionId': 'sub_server',
          'keyId': '',
          'planId': 'plan_monthly',
        },
      );

      final result = await prepareRazorpayCheckout(
        callable,
        planId: 'plan_monthly',
        customerContact: '+919876543210',
      );

      expect(result.getLeft().toNullable(), kPaymentsUnavailableMessage);
    },
  );

  test('maps internal CF errors to checkout start failed (hides raw)', () async {
    when(
      () => callable.createRazorpaySubscription(planId: 'plan_monthly'),
    ).thenThrow(
      FirebaseFunctionsException(
        code: 'internal',
        message: 'stack [secret-key]',
        details: null,
      ),
    );

    final result = await prepareRazorpayCheckout(
      callable,
      planId: 'plan_monthly',
      customerContact: '+919876543210',
    );

    expect(result.getLeft().toNullable(), kCheckoutStartFailedMessage);
    expect(result.getLeft().toNullable(), isNot(contains('secret')));
  });
}
