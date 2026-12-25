import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/workspace_creation_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('free plan allows up to 3 workspaces by effective count', () {
    expect(
      WorkspaceCreationPolicy.canCreateWorkspace(
        plan: SubscriptionPlan.free,
        workspacesCreatedCount: 2,
        ownedAdminWorkspaceCount: 1,
      ),
      isTrue,
    );
    expect(
      WorkspaceCreationPolicy.canCreateWorkspace(
        plan: SubscriptionPlan.free,
        workspacesCreatedCount: 2,
        ownedAdminWorkspaceCount: 3,
      ),
      isFalse,
    );
    expect(
      WorkspaceCreationPolicy.canCreateWorkspace(
        plan: SubscriptionPlan.free,
        workspacesCreatedCount: 3,
        ownedAdminWorkspaceCount: 0,
      ),
      isFalse,
    );
  });

  test('pro plan has no workspace cap', () {
    expect(
      WorkspaceCreationPolicy.canCreateWorkspace(
        plan: SubscriptionPlan.pro,
        workspacesCreatedCount: 99,
        ownedAdminWorkspaceCount: 99,
      ),
      isTrue,
    );
  });

  test('grandfathered owners above limit cannot add more on free', () {
    expect(
      WorkspaceCreationPolicy.canCreateWorkspace(
        plan: SubscriptionPlan.free,
        workspacesCreatedCount: 5,
        ownedAdminWorkspaceCount: 5,
      ),
      isFalse,
    );
  });
}