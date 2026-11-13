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
    super.teamIds,
    super.teamRoles,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': uid,
      'workspace_id': workspaceId,
      'member_name': memberName,
      'login': githubUsername,
      'email': memberEmail,
      'avatar_url': memberAvatarUrl,
      'role': role,
      'joined_at': joinedAt.toIso8601String(),
      'invited_by': invitedBy,
      'team_ids': teamIds,
      'team_roles': teamRoles,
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
    List<String>? teamIds,
    Map<String, String>? teamRoles,
  }) {
    final invitee = map['invitee'];
    final inviter = map['inviter'];
    final inviteeMap = (invitee is Map<String, dynamic>) ? invitee : map;
    final inviterMap =
        (inviter is Map<String, dynamic>) ? inviter : const <String, dynamic>{};

    final login = (inviteeMap['login'] ?? map['login'] ?? '') as String;
    final grantedRole = role.isNotEmpty
        ? role
        : ((map['permissions'] ?? map['role'] ?? '') as String);
    final memberUid =
        (inviteeMap['id'] ?? map['id'] ?? map['login'] ?? '').toString();

    return MemberModel(
      uid: memberUid,
      memberName:
          (inviteeMap['name'] ??
                  inviteeMap['login'] ??
                  map['name'] ??
                  login)
              as String,
      memberEmail: (inviteeMap['email'] ?? map['email'] ?? '') as String,
      memberAvatarUrl:
          (inviteeMap['avatar_url'] ??
                  map['avatar_url'] ??
                  inviterMap['avatar_url'] ??
                  '')
              as String,
      role: grantedRole,
      joinedAt: joinedAt ?? DateTime.now(),
      githubUsername: login,
      workspaceId: (map['workspace_id'] ?? workspaceId) as String,
      invitedBy: invitedBy.isNotEmpty
          ? invitedBy
          : ((map['invited_by'] ?? inviterMap['login'] ?? '') as String),
      teamIds: teamIds ?? _readStringList(map['team_ids']),
      teamRoles: teamRoles ?? _readStringMap(map['team_roles']),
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
      teamIds: _readStringList(data['team_ids']),
      teamRoles: _readStringMap(data['team_roles']),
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
    List<String>? teamIds,
    Map<String, String>? teamRoles,
  }) {
    return MemberModel(
      uid: uid ?? this.uid,
      role: role ?? this.role,
      invitedBy: invitedBy ?? this.invitedBy,
      joinedAt: joinedAt ?? this.joinedAt,
      workspaceId: workspaceId ?? this.workspaceId,
      memberName: memberName ?? this.memberName,
      memberEmail: memberEmail ?? this.memberEmail,
      memberAvatarUrl: memberAvatarUrl ?? this.memberAvatarUrl,
      githubUsername: githubUsername ?? this.githubUsername,
      teamIds: teamIds ?? this.teamIds,
      teamRoles: teamRoles ?? this.teamRoles,
    );
  }

  static List<String> _readStringList(dynamic value) {
    if (value is! List) return const [];
    return value.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
  }

  static Map<String, String> _readStringMap(dynamic value) {
    if (value is! Map) return const {};
    return value.map(
      (key, val) => MapEntry(key.toString(), val?.toString() ?? ''),
    );
  }
}
