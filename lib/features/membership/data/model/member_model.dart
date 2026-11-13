import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';

class MemberModel extends MemberEntity {
  MemberModel({
    required super.uid,
    required super.memberName,
    required super.memberEmail,
    required super.memberAvatarUrl,
    required super.role,
    required super.joinedAt,
    required super.githubUsername,
    required super.workspaceId,
    required super.invitedBy,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': super.uid,
      'workspace_id': super.workspaceId,
      'member_name': super.memberName,
      'login': super.githubUsername,
      'email': super.memberEmail,
      'avatar_url': super.memberAvatarUrl,
      'role': super.role,
      'joined_at': super.joinedAt.toIso8601String(),
      'invited_by': super.invitedBy,
    };
  }

  /// Parses either a flat GitHub user map (e.g. search results) or the nested
  /// "Add a collaborator" invitation response. The invitation response nests
  /// the target user under `invitee` and the granting admin under `inviter`,
  /// with the granted permission under `permissions`.
  factory MemberModel.fromMap({
    required Map<String, dynamic> map,
    String workspaceId = '',
    String role = '',
    String invitedBy = '',
    DateTime? joinedAt,
  }) {
    final invitee = map['invitee'];
    final inviter = map['inviter'];
    final inviteeMap = (invitee is Map<String, dynamic>) ? invitee : map;
    final inviterMap = (inviter is Map<String, dynamic>) ? inviter : const <String, dynamic>{};

    final login = (inviteeMap['login'] ?? map['login'] ?? '') as String;
    final grantedRole = role.isNotEmpty
        ? role
        : ((map['permissions'] ?? map['role'] ?? '') as String);
    final memberUid = (inviteeMap['id'] ?? map['id'] ?? map['login'] ?? '').toString();

    return MemberModel(
      uid: memberUid,
      memberName: (inviteeMap['name'] ?? inviteeMap['login'] ?? map['name'] ?? login) as String,
      memberEmail: (inviteeMap['email'] ?? map['email'] ?? '') as String,
      memberAvatarUrl: (inviteeMap['avatar_url'] ?? map['avatar_url'] ?? inviterMap['avatar_url'] ?? '') as String,
      role: grantedRole,
      joinedAt: joinedAt ?? DateTime.now(),
      githubUsername: login,
      workspaceId: (map['workspace_id'] ?? workspaceId) as String,
      invitedBy: invitedBy.isNotEmpty
          ? invitedBy
          : ((map['invited_by'] ?? inviterMap['login'] ?? '') as String),
    );
  }

  /// Parses a member document from the `Workspaces/{workspaceId}/Members`
  /// Firestore sub-collection. [uid] is the document id (the GitHub numeric
  /// user id) and [workspaceId] the owning workspace.
  factory MemberModel.fromFirestore({
    required Map<String, dynamic> data,
    required String uid,
    required String workspaceId,
  }) {
    final joinedAtRaw = data['joined_at'] as String?;
    return MemberModel(
      uid: uid,
      workspaceId: (data['workspace_id'] ?? workspaceId) as String,
      memberName: (data['member_name'] ?? data['login'] ?? '') as String,
      githubUsername: (data['login'] ?? '') as String,
      memberEmail: (data['email'] ?? '') as String,
      memberAvatarUrl: (data['avatar_url'] ?? '') as String,
      role: (data['role'] ?? '') as String,
      invitedBy: data['invited_by'] as String?,
      joinedAt: joinedAtRaw != null
          ? DateTime.tryParse(joinedAtRaw) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  MemberModel copyWith({
    String? uid,
    String? workspaceId,
    String? memberName,
    String? githubUsername,
    String? memberAvatarUrl,
    String? memberEmail,
    String? role,
    String? invitedBy,
    DateTime? joinedAt,
  }) {
    return MemberModel(
      uid: uid ?? super.uid,
      role: role ?? super.role,
      invitedBy: invitedBy ?? super.invitedBy,
      joinedAt: joinedAt ?? super.joinedAt,
      workspaceId: workspaceId ?? super.workspaceId,
      memberName: memberName ?? super.memberName,
      memberEmail: memberEmail ?? super.memberEmail,
      memberAvatarUrl: memberAvatarUrl ?? super.memberAvatarUrl,
      githubUsername: githubUsername ?? super.githubUsername,
    );
  }
}
