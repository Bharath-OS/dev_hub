import 'package:dev_hub/core/utils/firestore_time.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';

/// Server billing view. Dates and [canCancel] come from Cloud Functions.
class BillingManagementState {
  final String plan;
  final String status;
  final String? period;
  final DateTime? renewsAt;
  final DateTime? startedAt;
  final DateTime? cancelledAt;
  final DateTime? accessUntil;
  final bool cancelAtPeriodEnd;
  final bool canCancel;
  final DateTime? cancelAvailableAt;
  final String? cancelBlockedReason;
  final DateTime? serverNow;

  const BillingManagementState({
    required this.plan,
    required this.status,
    this.period,
    this.renewsAt,
    this.startedAt,
    this.cancelledAt,
    this.accessUntil,
    this.cancelAtPeriodEnd = false,
    this.canCancel = false,
    this.cancelAvailableAt,
    this.cancelBlockedReason,
    this.serverNow,
  });

  factory BillingManagementState.fromSnapshot(UserBillingSnapshot snapshot) {
    return BillingManagementState(
      plan: snapshot.plan.name,
      status: snapshot.status,
      period: snapshot.period,
      renewsAt: snapshot.renewsAt,
      startedAt: snapshot.startedAt,
      cancelledAt: snapshot.cancelledAt,
      accessUntil: snapshot.accessUntil,
      cancelAtPeriodEnd: snapshot.cancelAtPeriodEnd,
    );
  }

  factory BillingManagementState.fromMap(Map<String, dynamic> map) {
    return BillingManagementState(
      plan: (map['plan'] as String?)?.trim().isNotEmpty == true
          ? (map['plan'] as String).trim()
          : 'free',
      status: (map['status'] as String?)?.trim().isNotEmpty == true
          ? (map['status'] as String).trim()
          : 'active',
      period: (map['period'] as String?)?.trim(),
      renewsAt: readFirestoreDateTime(map['renewsAt']),
      startedAt: readFirestoreDateTime(map['startedAt']),
      cancelledAt: readFirestoreDateTime(map['cancelledAt']),
      accessUntil: readFirestoreDateTime(map['accessUntil']),
      cancelAtPeriodEnd: map['cancelAtPeriodEnd'] == true,
      canCancel: map['canCancel'] == true,
      cancelAvailableAt: readFirestoreDateTime(map['cancelAvailableAt']),
      cancelBlockedReason: (map['cancelBlockedReason'] as String?)?.trim(),
      serverNow: readFirestoreDateTime(map['serverNow']),
    );
  }
}
