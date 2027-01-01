import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_limit.dart';
import 'package:dev_hub/features/subscription/presentation/paywall/paywall_launcher.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showStakeholderInviteLimitDialog(BuildContext context) async {
  final upgrade = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Upgrade to Pro'),
      content: const Text(StakeholderInviteLimit.freePlanLimitMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Not now'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Upgrade to Pro'),
        ),
      ],
    ),
  );
  if (upgrade == true && context.mounted) {
    await PaywallLauncher.show(context);
  }
}
