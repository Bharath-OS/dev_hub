import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/subscription/data/repository/subscription_verify_repository.dart';
import 'package:dev_hub/features/subscription/domain/payments_error_messages.dart';
import 'package:dev_hub/features/subscription/domain/payments_messages.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/subscription_test_doubles.dart';

void main() {
  late MockSubscriptionCallableDatasource datasource;
  late SubscriptionVerifyRepository repository;

  setUp(() {
    datasource = MockSubscriptionCallableDatasource();
    repository = SubscriptionVerifyRepository(datasource: datasource);
  });

  test('maps callable response to verify result', () async {
    when(
      () => datasource.verifyRazorpaySubscription(
        razorpayPaymentId: 'pay_1',
        razorpaySubscriptionId: 'sub_1',
        razorpaySignature: 'sig_1',
      ),
    ).thenAnswer((_) async => {'plan': 'pro', 'status': 'active'});

    final result = await repository.verify(
      razorpayPaymentId: 'pay_1',
      razorpaySubscriptionId: 'sub_1',
      razorpaySignature: 'sig_1',
    );

    expect(result.isRight(), isTrue);
    result.fold((_) => fail('expected right'), (verified) {
      expect(verified.plan, 'pro');
      expect(verified.status, 'active');
      expect(verified.isProActive, isTrue);
    });
  });

  test('verify with no args for pending reconcile', () async {
    when(
      () => datasource.verifyRazorpaySubscription(
        razorpayPaymentId: null,
        razorpaySubscriptionId: null,
        razorpaySignature: null,
      ),
    ).thenAnswer((_) async => {'plan': 'pro', 'status': 'active'});

    final result = await repository.verify();
    expect(result.getRight().toNullable()?.isProActive, isTrue);
  });

  test('surfaces failed-precondition as payments unavailable', () async {
    when(
      () => datasource.verifyRazorpaySubscription(
        razorpayPaymentId: any(named: 'razorpayPaymentId'),
        razorpaySubscriptionId: any(named: 'razorpaySubscriptionId'),
        razorpaySignature: any(named: 'razorpaySignature'),
      ),
    ).thenThrow(
      FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'No subscription to verify',
        details: null,
      ),
    );

    final result = await repository.verify();
    expect(result.getLeft().toNullable(), kPaymentsUnavailableMessage);
  });

  test('maps other Firebase errors to left without crashing', () async {
    when(
      () => datasource.verifyRazorpaySubscription(
        razorpayPaymentId: any(named: 'razorpayPaymentId'),
        razorpaySubscriptionId: any(named: 'razorpaySubscriptionId'),
        razorpaySignature: any(named: 'razorpaySignature'),
      ),
    ).thenThrow(
      FirebaseFunctionsException(
        code: 'internal',
        message: 'Could not verify subscription',
        details: null,
      ),
    );

    final result = await repository.verify(razorpayPaymentId: 'pay_x');
    expect(result.getLeft().toNullable(), kCheckoutVerifyPendingMessage);
    expect(
      result.getLeft().toNullable(),
      isNot(contains('Could not verify subscription')),
    );
  });
}
