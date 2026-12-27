/// Maps a Firebase Auth uid to a stable positive 32-bit Agora RTC uid.
///
/// Uses FNV-1a over UTF-8 bytes so Dart clients and the Python token function
/// derive the same value. Agora reserves uid `0`; never return it.
int agoraUidFromFirebaseAuth(String firebaseUid) {
  final trimmed = firebaseUid.trim();
  if (trimmed.isEmpty) {
    throw ArgumentError.value(firebaseUid, 'firebaseUid', 'must be non-empty');
  }

  var hash = 0x811c9dc5;
  for (final unit in trimmed.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }

  final uid = hash & 0x7fffffff;
  return uid == 0 ? 1 : uid;
}
