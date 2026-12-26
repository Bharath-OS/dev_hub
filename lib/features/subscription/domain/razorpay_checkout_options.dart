abstract final class RazorpayCheckoutOptions {
  static Map<String, dynamic> forSubscription({
    required String keyId,
    required String subscriptionId,
    required String customerName,
    required String customerEmail,
    required String customerContact,
    required String description,
  }) {
    return {
      'key': keyId,
      'subscription_id': subscriptionId,
      'name': 'DevHub Pro',
      'description': description,
      'recurring': true,
      'prefill': {
        'name': customerName,
        'email': customerEmail,
        'contact': customerContact,
      },
    };
  }
}
