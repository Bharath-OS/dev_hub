import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';

class StakeholderEntity {
  final String id;
  final String email;
  final StakeholderStatus status;
  final String inviteToken;
  final String workspaceName;
  final String invitedBy;
  final DateTime invitedAt;
  final DateTime? respondedAt;
  final String? linkedAuthUid;
  final DateTime? lastNotifiedAt;

  const StakeholderEntity({
    required this.id,
    required this.email,
    required this.status,
    required this.inviteToken,
    required this.workspaceName,
    required this.invitedBy,
    required this.invitedAt,
    this.respondedAt,
    this.linkedAuthUid,
    this.lastNotifiedAt,
  });
}
