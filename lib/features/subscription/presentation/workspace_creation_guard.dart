import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/domain/workspace_creation_policy.dart';
import 'package:dev_hub/features/subscription/domain/workspace_ownership_counter.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:dev_hub/features/subscription/presentation/widgets/upgrade_prompt_sheet.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<bool> ensureCanCreateWorkspace(
  BuildContext context,
  WidgetRef ref,
) async {
  final auth = context.read<AuthBloc>().state;
  if (auth is! AuthenticatedState) return false;

  final wsState = context.read<WorkspaceBloc>().state;
  final workspaces = wsState is WorkspaceDisplayState
      ? wsState.workspaces
      : <WorkspaceEntity>[];

  final billingAsync = ref.read(userBillingSnapshotProvider(auth.user.id));
  final UserBillingSnapshot billing = billingAsync.maybeWhen(
    data: (v) => v,
    orElse: () => UserBillingSnapshot.fromUserFields(
      subscription: auth.user.subscription,
    ),
  );

  final owned = countOwnedAdminWorkspaces(
    workspaces: workspaces,
    githubId: auth.user.githubId.toString(),
  );

  if (WorkspaceCreationPolicy.canCreateWorkspace(
    plan: billing.plan,
    workspacesCreatedCount: billing.workspacesCreatedCount,
    ownedAdminWorkspaceCount: owned,
  )) {
    return true;
  }

  await UpgradePromptSheet.show(context);
  return false;
}
