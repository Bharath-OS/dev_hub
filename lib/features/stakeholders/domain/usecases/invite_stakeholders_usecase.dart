import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_email.dart';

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
  }) async {
    final normalized = StakeholderEmail.dedupeAndNormalize(emails);
    final invalid = normalized
        .where((e) => !StakeholderEmail.isValid(e))
        .toList();
    if (invalid.isNotEmpty) {
      throw InvalidStakeholderEmailsException(invalid);
    }
    if (normalized.isEmpty) return;

    return _repository.inviteStakeholders(
      workspaceId: workspaceId,
      workspaceName: workspaceName,
      invitedByUid: invitedByUid,
      invitedByDisplayName: invitedByDisplayName,
      emails: normalized,
    );
  }
}
