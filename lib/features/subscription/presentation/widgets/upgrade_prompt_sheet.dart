import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan_catalog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class UpgradePromptSheet extends StatelessWidget {
  const UpgradePromptSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const UpgradePromptSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final limit = SubscriptionPlanCatalog.all
        .firstWhere((p) => p.workspaceLimit != null)
        .workspaceLimit!;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Workspace limit reached',
              style: AppTextStyles.title.copyWith(
                color: AppColors.headingOf(context),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Free includes up to $limit workspaces you create. Upgrade to Pro for unlimited workspaces (₹${SubscriptionPlanCatalog.proMonthlyInr}/month).',
              style: AppTextStyles.body.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.push(AppRoutePaths.subscriptionPlans);
              },
              child: const Text('View Pro plan'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Not now'),
            ),
          ],
        ),
      ),
    );
  }
}
