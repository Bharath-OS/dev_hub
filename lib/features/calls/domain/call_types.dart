enum CallMediaType {
  voice,
  video,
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