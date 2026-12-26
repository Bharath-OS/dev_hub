import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';

abstract interface class StakeholderRepository {
  Stream<List<StakeholderEntity>> watchStakeholders({
    required String workspaceId,
  });

  Future<void> inviteStakeholders({
    required String workspaceId,
    required String workspaceName,
    required String invitedByUid,
    String invitedByDisplayName = '',
    required List<String> emails,
  });

  Future<void> reinviteStakeholder({
    required String workspaceId,
    required String stakeholderId,
  });

  /// Updates [lastNotifiedAt] for a pending invite (triggers email function).
  Future<void> resendStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  });

  /// Removes a pending invite document (admin revoke).
  Future<void> revokeStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  });
}
