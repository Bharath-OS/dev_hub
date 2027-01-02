import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/workspace/domain/announcement_posting.dart';
import 'package:image_picker/image_picker.dart';

class WorkspaceEntity {
  final String id;
  final String name;
  final String description;
  final String? avatarUrl;
  final String orgId;
  final String githubOrgLogin;
  final String repositoryName;
  final String adminId;
  final List<String> adminUids;
  final List<String> memberUids;

  /// GitHub ids that lead at least one team. Firestore rules cannot scan teams.
  final List<String> teamLeadIds;

  /// Who may post in the announcement channel. Missing values mean admins.
  final AnnouncementPosting announcementPosting;
  List<MemberEntity> members;
  int numberOfTeams;
  final DateTime createdAt;
  final DateTime updatedAt;

  WorkspaceEntity({
    required this.name,
    this.description = '',
    required this.id,
    this.avatarUrl,
    required this.orgId,
    required this.githubOrgLogin,
    required this.repositoryName,
    required this.adminId,
    List<String>? adminUids,
    List<String>? memberUids,
    List<String>? teamLeadIds,
    AnnouncementPosting? announcementPosting,
    this.members = const [],
    this.numberOfTeams = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : adminUids = adminUids ?? [adminId],
       memberUids = memberUids ?? [adminId],
       teamLeadIds = teamLeadIds ?? const [],
       announcementPosting = announcementPosting ?? AnnouncementPosting.admins,
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();
}

class WorkspaceParams {
  final String id;
  final String? name;
  final String? description;
  final String? avatarUrl;
  final XFile? avatarFile;
  final String? orgId;
  final String? githubOrgLogin;
  final String? repositoryName;
  final String? adminId;
  final List<String>? adminUids;
  final List<String>? memberUids;
  final String? announcementPosting;
  final int? numberOfTeams;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? ownerFirebaseUid;

  WorkspaceParams({
    this.name,
    this.description,
    required this.id,
    this.avatarUrl,
    this.avatarFile,
    this.orgId,
    this.githubOrgLogin,
    this.repositoryName,
    this.adminId,
    this.adminUids,
    this.memberUids,
    this.announcementPosting,
    this.numberOfTeams = 0,
    this.createdAt,
    this.updatedAt,
    this.ownerFirebaseUid,
  });
}
