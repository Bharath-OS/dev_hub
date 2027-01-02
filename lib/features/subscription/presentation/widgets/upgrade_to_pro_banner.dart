import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/workspace_creation_policy.dart';
import 'package:dev_hub/features/subscription/presentation/paywall/paywall_launcher.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class UpgradeToProBanner extends ConsumerWidget {
  const UpgradeToProBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = context.watch<AuthBloc>().state;
    final uid = userFromAuthState(auth)?.id ?? '';
    final billing = ref.watch(userBillingSnapshotProvider(uid));

    ref.listen(userBillingSnapshotProvider(uid), (previous, next) {
      next.whenData((snapshot) {
        if (!snapshot.needsPendingVerification || uid.isEmpty) return;
        ref
            .read(subscriptionVerifyProvider.notifier)
            .reconcilePendingIfNeeded(uid: uid, snapshot: snapshot)
            .then((verified) {
              if (verified?.isProActive == true) {
                ref.invalidate(userBillingSnapshotProvider(uid));
              }
            });
      });
    });

    final isPro = billing.maybeWhen(
      data: (s) => s.plan == SubscriptionPlan.pro && s.status == 'active',
      orElse: () => false,
    );
    if (isPro || (uid.isNotEmpty && billing.isLoading)) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Material(
        color: AppColors.accentOf(context),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => PaywallLauncher.show(context),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(
                  Icons.workspace_premium,
                  color: AppColors.onAccentOf(context),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Upgrade to Pro',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.onAccentOf(context),
                        ),
                      ),
                      Text(
                        'Free includes ${WorkspaceCreationPolicy.freeWorkspaceLimit} workspaces · Pro is unlimited',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.onAccentOf(
                            context,
                          ).withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: AppColors.onAccentOf(context).withValues(alpha: 0.92),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
