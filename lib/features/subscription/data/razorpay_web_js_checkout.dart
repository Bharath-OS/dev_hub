import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:dev_hub/features/subscription/domain/razorpay_checkout_options.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';

typedef RazorpayWebHandler = void Function();
typedef RazorpayWebSuccessHandler =
    void Function({
      String? paymentId,
      String? subscriptionId,
      String? signature,
    });

@JS('Razorpay')
extension type RazorpayJs._(JSObject _) implements JSObject {
  external factory RazorpayJs(JSObject options);
  external void open();
  external void on(JSString event, JSFunction handler);
}

/// Opens Razorpay Checkout.js using the same options contract as mobile.
class RazorpayWebJsCheckout {
  void open({
    required RazorpayCheckoutRequest request,
    required RazorpayWebSuccessHandler onSuccess,
    required void Function(String? message) onError,
    required RazorpayWebHandler onExternal,
    required RazorpayWebHandler onDismiss,
  }) {
    final options =
        RazorpayCheckoutOptions.forSubscription(
              keyId: request.keyId,
              subscriptionId: request.subscriptionId,
              customerName: request.customerName,
              customerEmail: request.customerEmail,
              customerContact: request.customerContact,
              description: request.planDescription,
            ).jsify()!
            as JSObject;

    final modal = JSObject();
    modal.setProperty(
      'ondismiss'.toJS,
      (() {
        onDismiss();
      }).toJS,
    );
    options.setProperty('modal'.toJS, modal);

    final instance = RazorpayJs(options);

    instance.on(
      'payment.success'.toJS,
      (JSAny? response) {
        onSuccess(
          paymentId: _stringProp(response, 'razorpay_payment_id'),
          subscriptionId: _stringProp(response, 'razorpay_subscription_id'),
          signature: _stringProp(response, 'razorpay_signature'),
        );
      }.toJS,
    );
    instance.on(
      'payment.failed'.toJS,
      (JSAny? response) {
        onError(_failureMessage(response));
      }.toJS,
    );
    instance.on(
      'payment.external_wallet'.toJS,
      () {
        onExternal();
      }.toJS,
    );

    instance.open();
  }

  String? _failureMessage(JSAny? response) {
    if (response case JSObject obj) {
      final error = obj.getProperty('error'.toJS);
      if (error case JSObject err) {
        final desc = err.getProperty('description'.toJS);
        if (desc?.isA<JSString>() ?? false) {
          return (desc! as JSString).toDart;
        }
      }
    }
    return 'Payment failed';
  }

  String? _stringProp(JSAny? response, String key) {
    if (response case JSObject obj) {
      final value = obj.getProperty(key.toJS);
      if (value?.isA<JSString>() ?? false) {
        final text = (value! as JSString).toDart.trim();
        return text.isEmpty ? null : text;
      }
    }
    return null;
  }
}
