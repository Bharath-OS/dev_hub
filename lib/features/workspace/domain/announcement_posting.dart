/// Who may send messages in the workspace announcement channel.
///
/// Missing or unknown workspace values mean [AnnouncementPosting.admins].
enum AnnouncementPosting {
  admins,
  teamLeads,
  everyone;

  static AnnouncementPosting parse(Object? raw) {
    switch (raw?.toString()) {
      case 'teamLeads':
        return AnnouncementPosting.teamLeads;
      case 'everyone':
        return AnnouncementPosting.everyone;
      case 'admins':
      default:
        return AnnouncementPosting.admins;
    }
  }

  String get wireName => switch (this) {
    AnnouncementPosting.admins => 'admins',
    AnnouncementPosting.teamLeads => 'teamLeads',
    AnnouncementPosting.everyone => 'everyone',
  };

  String get label => switch (this) {
    AnnouncementPosting.admins => 'Admins only',
    AnnouncementPosting.teamLeads => 'Admins and team leads',
    AnnouncementPosting.everyone => 'Everyone',
  };
}

/// Media scope used for announcement uploads. Team ids are numeric, so this
/// cannot collide with a team chat folder.
const kAnnouncementChatScopeId = 'announcement';

bool isWorkspaceAnnouncementAdmin({
  required String githubId,
  required String adminId,
  required List<String> adminUids,
}) {
  final id = githubId.trim();
  if (id.isEmpty) return false;
  return adminId == id || adminUids.contains(id);
}

bool isWorkspaceAnnouncementMember({
  required String githubId,
  required String adminId,
  required List<String> adminUids,
  required List<String> memberUids,
}) {
  final id = githubId.trim();
  if (id.isEmpty) return false;
  if (isWorkspaceAnnouncementAdmin(
    githubId: id,
    adminId: adminId,
    adminUids: adminUids,
  )) {
    return true;
  }
  return memberUids.contains(id);
}

/// Matches the Firestore create rule for announcement messages.
bool canPostAnnouncement({
  required String githubId,
  required String adminId,
  required List<String> adminUids,
  required List<String> memberUids,
  required List<String> teamLeadIds,
  required AnnouncementPosting posting,
}) {
  final id = githubId.trim();
  if (!isWorkspaceAnnouncementMember(
    githubId: id,
    adminId: adminId,
    adminUids: adminUids,
    memberUids: memberUids,
  )) {
    return false;
  }
  if (isWorkspaceAnnouncementAdmin(
    githubId: id,
    adminId: adminId,
    adminUids: adminUids,
  )) {
    return true;
  }
  switch (posting) {
    case AnnouncementPosting.admins:
      return false;
    case AnnouncementPosting.teamLeads:
      return teamLeadIds.contains(id);
    case AnnouncementPosting.everyone:
      return true;
  }
}

String announcementPostingDeniedMessage(AnnouncementPosting posting) {
  return switch (posting) {
    AnnouncementPosting.admins =>
      'Only workspace admins can message in Announcements.',
    AnnouncementPosting.teamLeads =>
      'Only workspace admins and team leads can message in Announcements.',
    AnnouncementPosting.everyone =>
      'Only workspace members can message in Announcements.',
  };
}

/// Announcement history is the full channel. Join time does not hide earlier
/// messages from a member who was added later.
List<T> announcementHistoryForMember<T>(List<T> messages) =>
    List<T>.unmodifiable(messages);

bool isAnnouncementChannelMessageType(String type) {
  return type == 'text' || type == 'image' || type == 'audio';
}
