import 'package:dev_hub/features/profile/domain/entitiy/org_member_preview_entity.dart';

class OrgMemberPreviewModel extends OrgMemberPreviewEntity {
  const OrgMemberPreviewModel({
    required super.displayName,
    required super.githubUsername,
    required super.roleLabel,
    super.avatarUrl,
  });

  factory OrgMemberPreviewModel.fromMap(Map<String, dynamic> map) {
    return OrgMemberPreviewModel(
      displayName: (map['name'] ?? map['display_name'] ?? map['login'] ?? '')
          as String,
      githubUsername: (map['login'] ?? map['github_username'] ?? '') as String,
      roleLabel: (map['role'] ?? map['role_label'] ?? 'member') as String,
      avatarUrl: (map['avatar_url'] ?? '') as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'name': super.displayName,
      'display_name': super.displayName,
      'login': super.githubUsername,
      'github_username': super.githubUsername,
      'role': super.roleLabel,
      'role_label': super.roleLabel,
      'avatar_url': super.avatarUrl ?? '',
    };
  }
}