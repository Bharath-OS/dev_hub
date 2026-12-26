import 'package:dev_hub/features/stakeholders/data/datasource/stakeholder_datasource.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';

class StakeholderRepositoryImpl implements StakeholderRepository {
  final StakeholderDatasource _datasource;

  StakeholderRepositoryImpl(this._datasource);

  @override
  Stream<List<StakeholderEntity>> watchStakeholders({
    required String workspaceId,
  }) {
    return _datasource
        .watchStakeholders(workspaceId: workspaceId)
        .map((models) => models.map((m) => m.toEntity()).toList());
  }

  @override
  Future<void> inviteStakeholders({
    required String workspaceId,
    required String workspaceName,
    required String invitedByUid,
    String invitedByDisplayName = '',
    required List<String> emails,
  }) {
    return _datasource.inviteStakeholders(
      workspaceId: workspaceId,
      workspaceName: workspaceName,
      invitedByUid: invitedByUid,
      invitedByDisplayName: invitedByDisplayName,
      emails: emails,
    );
  }

  @override
  Future<void> reinviteStakeholder({
    required String workspaceId,
    required String stakeholderId,
  }) {
    return _datasource.reinviteStakeholder(
      workspaceId: workspaceId,
      stakeholderId: stakeholderId,
    );
  }

  @override
  Future<void> resendStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) {
    return _datasource.resendStakeholderInvite(
      workspaceId: workspaceId,
      stakeholderId: stakeholderId,
    );
  }

  @override
  Future<void> revokeStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) {
    return _datasource.revokeStakeholderInvite(
      workspaceId: workspaceId,
      stakeholderId: stakeholderId,
    );
  }
}
