import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';

class StakeholderModel {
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

  const StakeholderModel({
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

  factory StakeholderModel.fromFirestore(String id, Map<String, dynamic> data) {
    return StakeholderModel(
      id: id,
      email: ((data['email'] as String?) ?? '').trim().toLowerCase(),
      status: StakeholderStatus.fromFirestore(data['status'] as String?),
      inviteToken: (data['inviteToken'] as String?) ?? '',
      workspaceName: (data['workspaceName'] as String?) ?? '',
      invitedBy: _readInvitedBy(data['invitedBy']),
      invitedAt: _readTimestamp(data['invitedAt']),
      respondedAt: _readOptionalTimestamp(data['respondedAt']),
      linkedAuthUid: data['linkedAuthUid'] as String?,
      lastNotifiedAt: _readOptionalTimestamp(data['lastNotifiedAt']),
    );
  }

  static String _readInvitedBy(Object? value) {
    if (value is String) return value;
    if (value is Map) {
      final map = Map<String, dynamic>.from(value);
      final displayName = (map['displayName'] ?? '').toString().trim();
      if (displayName.isNotEmpty) return displayName;
      return (map['firebaseUid'] ?? map['githubId'] ?? '').toString();
    }
    return '';
  }

  static DateTime _readTimestamp(Object? value) {
    if (value is Timestamp) return value.toDate();
    return DateTime.tryParse(value?.toString() ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0);
  }

  static DateTime? _readOptionalTimestamp(Object? value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    return DateTime.tryParse(value.toString());
  }

  StakeholderEntity toEntity() => StakeholderEntity(
    id: id,
    email: email,
    status: status,
    inviteToken: inviteToken,
    workspaceName: workspaceName,
    invitedBy: invitedBy,
    invitedAt: invitedAt,
    respondedAt: respondedAt,
    linkedAuthUid: linkedAuthUid,
    lastNotifiedAt: lastNotifiedAt,
  );
}
