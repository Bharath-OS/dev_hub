import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/subscription/data/datasource/subscription_callable_datasource.dart';
import 'package:dev_hub/features/subscription/data/razorpay_config.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';

Future<Either<String, RazorpayCheckoutRequest>> prepareRazorpayCheckout(
  SubscriptionCallableDatasource callable, {
  required String planId,
  required String customerContact,
}) async {
  if (!RazorpayConfig.isConfigured) {
    return left('Payments not configured yet');
  }
  try {
    final data = await callable.createRazorpaySubscription(planId: planId);
    if (data['configured'] == false) {
      return left(
        (data['message'] as String?) ?? 'Payments not configured yet',
      );
    }
    final subscriptionId = (data['subscriptionId'] as String?)?.trim() ?? '';
    final keyId = (data['keyId'] as String?)?.trim() ?? RazorpayConfig.keyId;
    if (subscriptionId.isEmpty || keyId.isEmpty) {
      return left('Could not start checkout. Try again later.');
    }
    final user = FirebaseAuth.instance.currentUser;
    return right(
      RazorpayCheckoutRequest(
        subscriptionId: subscriptionId,
        keyId: keyId,
        planId: planId,
        planDescription: 'DevHub Pro subscription',
        customerName: user?.displayName ?? 'DevHub user',
        customerEmail: user?.email ?? '',
        customerContact: customerContact,
      ),
    );
  } on FirebaseFunctionsException catch (e) {
    if (e.code == 'failed-precondition') {
      return left(e.message ?? 'Payments not configured yet');
    }
    if (e.code == 'invalid-argument') {
      return left(e.message ?? 'Unknown subscription plan');
    }
    return left(e.message ?? 'Could not start payment');
  } catch (_) {
    return left('Could not start payment');
  }
}
