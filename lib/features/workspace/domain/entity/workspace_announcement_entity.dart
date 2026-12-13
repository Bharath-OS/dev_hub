class WorkspaceAnnouncementEntity {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final String createdByUid;
  final String createdByName;
  final bool pinned;

  const WorkspaceAnnouncementEntity({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.createdByUid,
    required this.createdByName,
    this.pinned = true,
  });
}