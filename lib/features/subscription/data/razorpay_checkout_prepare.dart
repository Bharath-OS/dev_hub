import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/subscription/data/datasource/subscription_callable_datasource.dart';
import 'package:dev_hub/features/subscription/data/razorpay_config.dart';
import 'package:dev_hub/features/subscription/domain/payments_messages.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';

void _logPaymentsDetail(String detail) {
  if (kDebugMode) {
    debugPrint('Payments: $detail');
  }
}

({String name, String email}) _customerIdentity() {
  try {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName?.trim();
    return (
      name: (displayName != null && displayName.isNotEmpty)
          ? displayName
          : 'DevHub user',
      email: user?.email ?? '',
    );
  } catch (_) {
    return (name: 'DevHub user', email: '');
  }
}

Future<Either<String, RazorpayCheckoutRequest>> prepareRazorpayCheckout(
  SubscriptionCallableDatasource callable, {
  required String planId,
  required String customerContact,
}) async {
  try {
    final data = await callable.createRazorpaySubscription(planId: planId);
    if (data['configured'] == false) {
      final technical =
          (data['message'] as String?) ?? 'Payments not configured yet';
      _logPaymentsDetail(technical);
      return left(kPaymentsUnavailableMessage);
    }
    final subscriptionId = (data['subscriptionId'] as String?)?.trim() ?? '';
    final serverKeyId = (data['keyId'] as String?)?.trim() ?? '';
    final keyId = serverKeyId.isNotEmpty ? serverKeyId : RazorpayConfig.keyId;
    if (subscriptionId.isEmpty || keyId.isEmpty) {
      _logPaymentsDetail(
        'Missing checkout fields '
        '(subscriptionId empty=${subscriptionId.isEmpty}, '
        'keyId empty=${keyId.isEmpty})',
      );
      return left(kPaymentsUnavailableMessage);
    }
    final identity = _customerIdentity();
    return right(
      RazorpayCheckoutRequest(
        subscriptionId: subscriptionId,
        keyId: keyId,
        planId: planId,
        planDescription: 'DevHub Pro subscription',
        customerName: identity.name,
        customerEmail: identity.email,
        customerContact: customerContact,
      ),
    );
  } on FirebaseFunctionsException catch (e) {
    if (e.code == 'failed-precondition') {
      _logPaymentsDetail(e.message ?? 'failed-precondition');
      return left(kPaymentsUnavailableMessage);
    }
    if (e.code == 'invalid-argument') {
      return left(e.message ?? 'Unknown subscription plan');
    }
    return left(e.message ?? 'Could not start payment');
  } catch (_) {
    return left('Could not start payment');
  }
}
