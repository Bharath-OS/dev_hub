import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_delivery_status_policy.dart';
import 'package:flutter_test/flutter_test.dart';

StakeholderEntity _pending({
  required DateTime invitedAt,
  DateTime? lastNotifiedAt,
}) {
  return StakeholderEntity(
    id: 'stk',
    email: 'a@b.com',
    status: StakeholderStatus.pending,
    inviteToken: 'tok',
    workspaceName: 'Ws',
    invitedBy: 'uid',
    invitedAt: invitedAt,
    lastNotifiedAt: lastNotifiedAt ?? invitedAt,
  );
}

void main() {
  final now = DateTime.utc(2026, 6, 1, 12);

  test('shows Sending only within 2 minutes when no delivery record', () {
    final status = resolveStakeholderDeliveryChipStatus(
      stakeholder: _pending(
        invitedAt: now.subtract(const Duration(minutes: 1)),
      ),
      delivery: null,
      now: now,
    );
    expect(status, StakeholderInviteDeliveryStatus.sending);
  });

  test(
    'falls back to Pending after grace when no delivery record (never forever Sending)',
    () {
      final status = resolveStakeholderDeliveryChipStatus(
        stakeholder: _pending(
          invitedAt: now.subtract(const Duration(minutes: 3)),
        ),
        delivery: null,
        now: now,
      );
      expect(status, StakeholderInviteDeliveryStatus.pending);
    },
  );

  test('stale invite from before deploy shows Pending not Sending', () {
    final status = resolveStakeholderDeliveryChipStatus(
      stakeholder: _pending(invitedAt: now.subtract(const Duration(days: 1))),
      delivery: null,
      now: now,
    );
    expect(status, StakeholderInviteDeliveryStatus.pending);
  });

  test('stale stored sending record older than grace becomes Pending', () {
    final status = resolveStakeholderDeliveryChipStatus(
      stakeholder: _pending(
        invitedAt: now.subtract(const Duration(hours: 1)),
      ),
      delivery: StakeholderInviteDelivery(
        stakeholderId: 'stk',
        status: StakeholderInviteDeliveryStatus.sending,
        updatedAt: now.subtract(const Duration(minutes: 3)),
      ),
      now: now,
    );
    expect(status, StakeholderInviteDeliveryStatus.pending);
  });

  test('fresh stored sending record stays Sending', () {
    final status = resolveStakeholderDeliveryChipStatus(
      stakeholder: _pending(
        invitedAt: now.subtract(const Duration(hours: 1)),
      ),
      delivery: StakeholderInviteDelivery(
        stakeholderId: 'stk',
        status: StakeholderInviteDeliveryStatus.sending,
        updatedAt: now.subtract(const Duration(seconds: 30)),
      ),
      now: now,
    );
    expect(status, StakeholderInviteDeliveryStatus.sending);
  });

  test('sending record without timestamp is treated as Pending', () {
    final status = resolveStakeholderDeliveryChipStatus(
      stakeholder: _pending(
        invitedAt: now.subtract(const Duration(hours: 1)),
      ),
      delivery: const StakeholderInviteDelivery(
        stakeholderId: 'stk',
        status: StakeholderInviteDeliveryStatus.sending,
      ),
      now: now,
    );
    expect(status, StakeholderInviteDeliveryStatus.pending);
  });

  test('uses delivery record Sent / Failed when present', () {
    expect(
      resolveStakeholderDeliveryChipStatus(
        stakeholder: _pending(
          invitedAt: now.subtract(const Duration(hours: 1)),
        ),
        delivery: const StakeholderInviteDelivery(
          stakeholderId: 'stk',
          status: StakeholderInviteDeliveryStatus.failed,
          reason: 'Email authentication failed',
        ),
        now: now,
      ),
      StakeholderInviteDeliveryStatus.failed,
    );
    expect(
      resolveStakeholderDeliveryChipStatus(
        stakeholder: _pending(
          invitedAt: now.subtract(const Duration(hours: 1)),
        ),
        delivery: const StakeholderInviteDelivery(
          stakeholderId: 'stk',
          status: StakeholderInviteDeliveryStatus.sent,
        ),
        now: now,
      ),
      StakeholderInviteDeliveryStatus.sent,
    );
  });

  test('resend within grace shows Sending again even without record', () {
    final status = resolveStakeholderDeliveryChipStatus(
      stakeholder: _pending(
        invitedAt: now.subtract(const Duration(hours: 5)),
        lastNotifiedAt: now.subtract(const Duration(seconds: 20)),
      ),
      delivery: null,
      now: now,
    );
    expect(status, StakeholderInviteDeliveryStatus.sending);
  });

  test('announcement key includes updatedAt', () {
    final a = StakeholderInviteDelivery(
      stakeholderId: 'stk',
      status: StakeholderInviteDeliveryStatus.failed,
      updatedAt: DateTime.utc(2026, 1, 1),
    );
    final b = StakeholderInviteDelivery(
      stakeholderId: 'stk',
      status: StakeholderInviteDeliveryStatus.failed,
      updatedAt: DateTime.utc(2026, 1, 2),
    );
    expect(
      deliveryFailureAnnouncementKey(a),
      isNot(deliveryFailureAnnouncementKey(b)),
    );
  });
}
