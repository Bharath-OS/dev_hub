import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/profile/presentation/widgets/profile_tile_item.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan_catalog.dart';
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
    final uid = auth is AuthenticatedState ? auth.user.id : '';
    final billing = ref.watch(userBillingSnapshotProvider(uid));

    final planLabel = billing.maybeWhen(
      data: (s) => SubscriptionPlanCatalog.forPlan(s.plan).title,
      orElse: () =>
          SubscriptionPlanCatalog.forPlan(SubscriptionPlan.free).title,
    );
    final statusWord = billing.maybeWhen(
      data: (s) => switch (s.status) {
        'active' => 'Active',
        'pending' => 'Payment pending',
        'cancelled' => 'Cancelled',
        'expired' => 'Expired',
        _ => s.status,
      },
      orElse: () => 'Active',
    );
    final isPro = billing.maybeWhen(
      data: (s) => s.plan.isPro,
      orElse: () => false,
    );
    final workspaceCopy = isPro
        ? 'Unlimited workspaces'
        : 'Up to ${WorkspaceCreationPolicy.freeWorkspaceLimit} workspaces you create';
    final subtitle = isPro
        ? '$planLabel · $statusWord · $workspaceCopy · Manage plan'
        : '$planLabel · $workspaceCopy · Manage plan';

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
        const SizedBox(height: 12),
        Container(
          key: const ValueKey('profile-entry-plan'),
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
