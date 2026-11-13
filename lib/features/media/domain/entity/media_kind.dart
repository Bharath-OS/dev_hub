enum MediaKind {
  image,
  file,
  audio;

  /// Value stored in the chat message `type` field.
  String get wireName => name;

  static MediaKind? fromWireName(String value) {
    for (final kind in MediaKind.values) {
      if (kind.name == value) return kind;
    }
    return null;
  }
}

enum MediaPickSource { gallery, camera }