import 'package:dev_hub/features/subscription/domain/customer_contact_normalizer.dart';

/// Builds Razorpay Standard Checkout options for Subscriptions.
///
/// Official Subscriptions checkout passes `subscription_id` and does **not**
/// pass `recurring`. The `recurring` flag is for charge-at-will / eMandate
/// flows, not Subscriptions Standard Checkout.
///
/// Docs:
/// - https://razorpay.com/docs/payments/subscriptions/integration-guide/
/// - https://razorpay.com/docs/payments/payment-gateway/flutter-integration/standard/integration-steps
abstract final class RazorpayCheckoutOptions {
  static Map<String, dynamic> forSubscription({
    required String keyId,
    required String subscriptionId,
    required String customerName,
    required String customerEmail,
    required String customerContact,
    required String description,
  }) {
    final options = <String, dynamic>{
      'key': keyId,
      'subscription_id': subscriptionId,
      'name': 'DevHub Pro',
      'description': description,
    };

    final prefill = <String, String>{};
    final name = customerName.trim();
    if (name.isNotEmpty) {
      prefill['name'] = name;
    }
    final email = customerEmail.trim();
    if (email.isNotEmpty) {
      prefill['email'] = email;
    }
    final contact = CustomerContactNormalizer.normalize(customerContact);
    if (contact != null) {
      prefill['contact'] = contact;
    }
    if (prefill.isNotEmpty) {
      options['prefill'] = prefill;
    }

    return options;
  }
}
