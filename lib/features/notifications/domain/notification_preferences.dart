/// User-level push preferences stored on `Users/{authUid}`.
class NotificationPreferences {
  final bool pushEnabled;
  final Set<String> mutedTeamChatKeys;

  const NotificationPreferences({
    this.pushEnabled = true,
    this.mutedTeamChatKeys = const {},
  });

  static String teamChatKey({
    required String workspaceId,
    required String teamId,
  }) =>
      '$workspaceId|$teamId';

  bool isTeamChatMuted({
    required String workspaceId,
    required String teamId,
  }) {
    return mutedTeamChatKeys.contains(
      teamChatKey(workspaceId: workspaceId, teamId: teamId),
    );
  }

  NotificationPreferences copyWith({
    bool? pushEnabled,
    Set<String>? mutedTeamChatKeys,
  }) {
    return NotificationPreferences(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      mutedTeamChatKeys: mutedTeamChatKeys ?? this.mutedTeamChatKeys,
    );
  }

  static NotificationPreferences fromUserFields(Map<String, dynamic>? data) {
    if (data == null) return const NotificationPreferences();
    final pushEnabled = data['pushNotificationsEnabled'] as bool? ?? true;
    final raw = data['mutedTeamChatKeys'];
    final muted = raw is List
        ? raw.map((e) => e.toString()).where((e) => e.contains('|')).toSet()
        : <String>{};
    return NotificationPreferences(
      pushEnabled: pushEnabled,
      mutedTeamChatKeys: muted,
    );
  }

  Map<String, dynamic> toUserFields() {
    return {
      'pushNotificationsEnabled': pushEnabled,
      'mutedTeamChatKeys': mutedTeamChatKeys.toList()..sort(),
    };
  }
}