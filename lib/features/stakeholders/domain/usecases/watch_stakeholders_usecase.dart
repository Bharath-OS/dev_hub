import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';

class WatchStakeholdersUseCase {
  final StakeholderRepository _repository;

  WatchStakeholdersUseCase(this._repository);

  Stream<List<StakeholderEntity>> call(String workspaceId) {
    return _repository.watchStakeholders(workspaceId: workspaceId);
  }
}
