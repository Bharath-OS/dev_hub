import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_limit.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_resend_policy.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';

class StakeholderResendNotPendingException implements Exception {
  final String stakeholderId;

  const StakeholderResendNotPendingException(this.stakeholderId);

  @override
  String toString() =>
      'Only pending invites can be resent (id: $stakeholderId).';
}

class RemoveStakeholderNotAcceptedException implements Exception {
  final String stakeholderId;

  const RemoveStakeholderNotAcceptedException(this.stakeholderId);

  @override
  String toString() =>
      'Only accepted stakeholders can be removed (id: $stakeholderId).';
}

class RevokeStakeholderNotPendingException implements Exception {
  final String stakeholderId;

  const RevokeStakeholderNotPendingException(this.stakeholderId);

  @override
  String toString() =>
      'Only pending invites can be revoked (id: $stakeholderId).';
}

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
    List<StakeholderEntity> existingStakeholders = const [],
    SubscriptionPlan plan = SubscriptionPlan.free,
  }) async {
    if (stakeholder.status != StakeholderStatus.rejected) {
      throw ReinviteStakeholderNotRejectedException(stakeholder.id);
    }
    StakeholderInviteLimit.ensureCanInvite(
      plan: plan,
      existing: existingStakeholders,
      additionalCount: 1,
    );
    return _repository.reinviteStakeholder(
      workspaceId: workspaceId,
      stakeholderId: stakeholder.id,
    );
  }

  Future<void> resendPending({
    required String workspaceId,
    required StakeholderEntity stakeholder,
    bool deliveryFailed = false,
  }) async {
    if (stakeholder.status != StakeholderStatus.pending) {
      throw StakeholderResendNotPendingException(stakeholder.id);
    }
    if (!StakeholderResendPolicy.canResend(
      lastNotifiedAt: stakeholder.lastNotifiedAt,
      deliveryFailed: deliveryFailed,
    )) {
      final remaining = StakeholderResendPolicy.timeUntilResend(
        lastNotifiedAt: stakeholder.lastNotifiedAt,
        deliveryFailed: deliveryFailed,
      );
      throw StakeholderResendCooldownException(
        remaining ?? StakeholderResendPolicy.cooldown,
      );
    }
    return _repository.resendStakeholderInvite(
      workspaceId: workspaceId,
      stakeholderId: stakeholder.id,
    );
  }

  Future<void> revokePending({
    required String workspaceId,
    required StakeholderEntity stakeholder,
  }) async {
    if (stakeholder.status != StakeholderStatus.pending) {
      throw RevokeStakeholderNotPendingException(stakeholder.id);
    }
    return _repository.revokeStakeholderInvite(
      workspaceId: workspaceId,
      stakeholderId: stakeholder.id,
    );
  }

  /// Deletes an accepted stakeholder so they no longer have workspace access.
  Future<void> removeAccepted({
    required String workspaceId,
    required StakeholderEntity stakeholder,
  }) async {
    if (stakeholder.status != StakeholderStatus.accepted) {
      throw RemoveStakeholderNotAcceptedException(stakeholder.id);
    }
    return _repository.revokeStakeholderInvite(
      workspaceId: workspaceId,
      stakeholderId: stakeholder.id,
    );
  }
}
