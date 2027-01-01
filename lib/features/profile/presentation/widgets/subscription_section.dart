import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/profile/presentation/widgets/profile_tile_item.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan_catalog.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/domain/workspace_creation_policy.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Profile entry for plan status and billing — always visible, icon + label.
class SubscriptionSection extends ConsumerWidget {
  const SubscriptionSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = context.watch<AuthBloc>().state;
    final uid = userFromAuthState(auth)?.id ?? '';
    final billing = uid.isEmpty
        ? const AsyncValue<UserBillingSnapshot>.error(
            'Sign in to load your plan.',
            StackTrace.empty,
          )
        : ref.watch(userBillingSnapshotProvider(uid));

    if (uid.isNotEmpty) {
      ref.listen(userBillingSnapshotProvider(uid), (previous, next) {
        next.whenData((snapshot) {
          if (!snapshot.needsPendingVerification) return;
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
    }

    final subtitle = billing.when(
      loading: () => 'Loading plan…',
      error: (_, _) => 'Could not load plan',
      data: (snapshot) {
        final planLabel = SubscriptionPlanCatalog.forPlan(snapshot.plan).title;
        final statusWord = switch (snapshot.status) {
          'active' => 'Active',
          'pending' => 'Payment pending',
          'cancelled' => 'Cancelled',
          'expired' => 'Expired',
          _ => snapshot.status,
        };
        final workspaceCopy = snapshot.plan.isPro
            ? 'Unlimited workspaces'
            : 'Up to ${WorkspaceCreationPolicy.freeWorkspaceLimit} workspaces you create';
        return '$planLabel · $statusWord · $workspaceCopy · Manage plan';
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Plan & billing',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.headingOf(context),
          ),
        ),
        SizedBox(height: 12),
        Container(
          key: ValueKey('profile-entry-plan'),
          decoration: BoxDecoration(
            color: AppColors.cardOf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderOf(context)),
          ),
          child: ProfileTileItem(
            icon: Icons.workspace_premium,
            title: 'Plan & billing',
            subtitle: subtitle,
            onTap: () => context.push(AppRoutePaths.subscriptionManage),
          ),
        ),
      ],
    );
  }
}
