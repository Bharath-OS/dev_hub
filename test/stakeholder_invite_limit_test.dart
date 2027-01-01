import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/stakeholder_invite_limit.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:flutter_test/flutter_test.dart';

StakeholderEntity _entity(String id, StakeholderStatus status) {
  return StakeholderEntity(
    id: id,
    email: '$id@example.com',
    status: status,
    inviteToken: 'tok',
    workspaceName: 'Demo',
    invitedBy: 'admin',
    invitedAt: DateTime.utc(2026, 1, 1),
  );
}

void main() {
  final twoActive = [
    _entity('a', StakeholderStatus.pending),
    _entity('b', StakeholderStatus.accepted),
  ];

  test('free plan counts pending and accepted toward the limit of two', () {
    expect(StakeholderInviteLimit.activeCount(twoActive), 2);
    expect(
      StakeholderInviteLimit.activeCount([
        ...twoActive,
        _entity('c', StakeholderStatus.rejected),
      ]),
      2,
    );
  });

  test('free plan allows inviting up to two stakeholders', () {
    expect(
      StakeholderInviteLimit.canInvite(
        plan: SubscriptionPlan.free,
        existing: const [],
        additionalCount: 2,
      ),
      isTrue,
    );
  });

  test('free plan blocks an invite that would pass two stakeholders', () {
    expect(
      StakeholderInviteLimit.canInvite(
        plan: SubscriptionPlan.free,
        existing: [_entity('a', StakeholderStatus.accepted)],
        additionalCount: 2,
      ),
      isFalse,
    );
    expect(
      StakeholderInviteLimit.canInvite(
        plan: SubscriptionPlan.free,
        existing: twoActive,
        additionalCount: 1,
      ),
      isFalse,
    );
  });

  test('rejected stakeholders do not occupy a free-plan slot', () {
    expect(
      StakeholderInviteLimit.canInvite(
        plan: SubscriptionPlan.free,
        existing: [
          _entity('a', StakeholderStatus.rejected),
          _entity('b', StakeholderStatus.rejected),
        ],
        additionalCount: 1,
      ),
      isTrue,
    );
  });

  test('reinviting a rejected stakeholder is blocked when free slots are full', () {
    expect(
      StakeholderInviteLimit.canInvite(
        plan: SubscriptionPlan.free,
        existing: twoActive,
        additionalCount: 1,
      ),
      isFalse,
    );
  });

  test('pro plan can invite past the free limit', () {
    expect(
      StakeholderInviteLimit.canInvite(
        plan: SubscriptionPlan.pro,
        existing: twoActive,
        additionalCount: 3,
      ),
      isTrue,
    );
  });

  test('free-plan limit copy asks the admin to upgrade', () {
    expect(
      StakeholderInviteLimit.freePlanLimitMessage,
      contains('two stakeholders'),
    );
    expect(
      StakeholderInviteLimit.freePlanLimitMessage.toLowerCase(),
      contains('pro'),
    );
  });
}
