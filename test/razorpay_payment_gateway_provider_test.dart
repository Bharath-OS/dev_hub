import 'package:dev_hub/features/subscription/data/razorpay_config.dart';
import 'package:dev_hub/features/subscription/data/razorpay_payment_gateway_impl.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/firebase_test_bootstrap.dart';

void main() {
  setUpAll(() async {
    await ensureFirebaseForTests();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('razorpay_flutter'),
          (call) async => null,
        );
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('razorpay_flutter'),
          null,
        );
  });

  test('selects real gateway when dart-define key id is empty', () {
    expect(RazorpayConfig.keyId, isEmpty);
    expect(RazorpayConfig.isConfigured, isFalse);

    final container = ProviderContainer();
    addTearDown(container.dispose);

    final gateway = container.read(razorpayPaymentGatewayProvider);

    expect(gateway, isA<RazorpayPaymentGatewayImpl>());
    expect(gateway, isNot(isA<NoOpRazorpayPaymentGateway>()));
  });
}
