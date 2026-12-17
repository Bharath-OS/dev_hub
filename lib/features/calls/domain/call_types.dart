enum CallMediaType {
  voice,
  video,
}

/// How invitees were chosen when the call was started.
enum TeamCallInviteMode {
  oneToOne,
  entireTeam,
  selectedMembers,
}

extension TeamCallInviteModeX on TeamCallInviteMode {
  String get firestoreValue => switch (this) {
        TeamCallInviteMode.oneToOne => 'one_to_one',
        TeamCallInviteMode.entireTeam => 'entire_team',
        TeamCallInviteMode.selectedMembers => 'selected',
      };

  static TeamCallInviteMode fromFirestore(String? raw) {
    return switch ((raw ?? '').trim().toLowerCase()) {
      'entire_team' => TeamCallInviteMode.entireTeam,
      'selected' => TeamCallInviteMode.selectedMembers,
      _ => TeamCallInviteMode.oneToOne,
    };
  }
}

enum TeamCallStatus {
  ringing,
  accepted,
  declined,
  missed,
  ended,
}

extension TeamCallStatusX on TeamCallStatus {
  String get firestoreValue => name;

  static TeamCallStatus fromFirestore(String? value) {
    return TeamCallStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => TeamCallStatus.ended,
    );
  }

  bool get isTerminal => switch (this) {
        TeamCallStatus.declined ||
        TeamCallStatus.missed ||
        TeamCallStatus.ended =>
          true,
        _ => false,
      };
}