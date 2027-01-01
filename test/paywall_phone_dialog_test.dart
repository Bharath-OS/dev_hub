import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/features/subscription/presentation/paywall/paywall_phone_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('phone dialog explains why the number is saved', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PaywallPhoneDialog())),
    );

    expect(find.text('Mobile number'), findsWidgets);
    expect(find.text('Country code'), findsOneWidget);
    expect(find.byKey(const Key('paywall-phone-country')), findsOneWidget);
    expect(find.byKey(const Key('paywall-phone-field')), findsOneWidget);
    expect(find.textContaining('Razorpay needs this number'), findsOneWidget);
    expect(find.textContaining('saves it only on this device'), findsOneWidget);

    final dialogPadding = tester.widget<Padding>(
      find
          .descendant(
            of: find.byType(PaywallPhoneDialog),
            matching: find.byType(Padding),
          )
          .first,
    );
    expect(dialogPadding.padding, const EdgeInsets.all(AppSpacing.lg));
  });
}
