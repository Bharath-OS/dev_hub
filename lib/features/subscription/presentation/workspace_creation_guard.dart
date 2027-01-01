import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/domain/workspace_creation_policy.dart';
import 'package:dev_hub/features/subscription/domain/workspace_ownership_counter.dart';
import 'package:dev_hub/features/subscription/presentation/paywall/paywall_launcher.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<bool> ensureCanCreateWorkspace(
  BuildContext context,
  WidgetRef ref,
) async {
  final user = userFromAuthState(context.read<AuthBloc>().state);
  if (user == null) return false;

  final wsState = context.read<WorkspaceBloc>().state;
  final workspaces = wsState is WorkspaceDisplayState
      ? wsState.workspaces
      : <WorkspaceEntity>[];

  final UserBillingSnapshot billing;
  // autoDispose providers need a listener while the first snapshot loads.
  final billingSub = ref.listenManual(
    userBillingSnapshotProvider(user.id),
    (_, _) {},
  );
  try {
    billing = await ref.read(userBillingSnapshotProvider(user.id).future);
  } catch (_) {
    billingSub.close();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not check your plan. Please try again.'),
        ),
      );
    }
    return false;
  }
  billingSub.close();

  final owned = countOwnedAdminWorkspaces(
    workspaces: workspaces,
    githubId: user.githubId.toString(),
  );

  if (WorkspaceCreationPolicy.canCreateWorkspace(
    plan: billing.plan,
    workspacesCreatedCount: billing.workspacesCreatedCount,
    ownedAdminWorkspaceCount: owned,
  )) {
    return true;
  }

  if (!context.mounted) return false;
  await PaywallLauncher.show(context);
  return false;
}
