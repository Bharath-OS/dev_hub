import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';

abstract final class StakeholderListFilter {
  StakeholderListFilter._();

  static List<StakeholderEntity> byStatus(
    List<StakeholderEntity> stakeholders,
    StakeholderStatus status,
  ) {
    final filtered = stakeholders.where((s) => s.status == status).toList();
    filtered.sort((a, b) => b.invitedAt.compareTo(a.invitedAt));
    return filtered;
  }
}
