import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_email.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_limit.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_validation.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';

class InvalidStakeholderEmailsException implements Exception {
  final List<String> invalidEmails;

  const InvalidStakeholderEmailsException(this.invalidEmails);

  @override
  String toString() =>
      'Invalid stakeholder emails: ${invalidEmails.join(', ')}';
}

class InviteStakeholdersUseCase {
  final StakeholderRepository _repository;

  InviteStakeholdersUseCase(this._repository);

  Future<void> call({
    required String workspaceId,
    required String workspaceName,
    required String invitedByUid,
    String invitedByDisplayName = '',
    required List<String> emails,
    List<StakeholderEntity> existingStakeholders = const [],
    String? inviterEmail,
    SubscriptionPlan plan = SubscriptionPlan.free,
  }) async {
    final normalized = StakeholderEmail.dedupeAndNormalize(emails);
    final invalid = normalized
        .where((e) => !StakeholderEmail.isValid(e))
        .toList();
    if (invalid.isNotEmpty) {
      throw InvalidStakeholderEmailsException(invalid);
    }
    if (normalized.isEmpty) return;

    StakeholderInviteValidation.ensureInvitable(
      normalizedEmails: normalized,
      existing: existingStakeholders,
      inviterEmail: inviterEmail,
    );
    StakeholderInviteLimit.ensureCanInvite(
      plan: plan,
      existing: existingStakeholders,
      additionalCount: normalized.length,
    );

    return _repository.inviteStakeholders(
      workspaceId: workspaceId,
      workspaceName: workspaceName,
      invitedByUid: invitedByUid,
      invitedByDisplayName: invitedByDisplayName,
      emails: normalized,
    );
  }
}
