import 'package:dev_hub/features/subscription/presentation/paywall/paywall_screen.dart';
import 'package:material_ui/material_ui.dart';

abstract final class PaywallLauncher {
  static Future<void> show(BuildContext context) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const PaywallScreen(),
      ),
    );
  }
}
