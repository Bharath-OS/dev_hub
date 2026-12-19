import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';

class ReinviteStakeholderNotRejectedException implements Exception {
  final String stakeholderId;

  const ReinviteStakeholderNotRejectedException(this.stakeholderId);

  @override
  String toString() =>
      'Stakeholder $stakeholderId is not rejected; re-invite only applies to rejected invites.';
}

class ReinviteStakeholderUseCase {
  final StakeholderRepository _repository;

  ReinviteStakeholderUseCase(this._repository);

  Future<void> call({
    required String workspaceId,
    required StakeholderEntity stakeholder,
  }) async {
    if (stakeholder.status != StakeholderStatus.rejected) {
      throw ReinviteStakeholderNotRejectedException(stakeholder.id);
    }
    return _repository.reinviteStakeholder(
      workspaceId: workspaceId,
      stakeholderId: stakeholder.id,
    );
  }
}