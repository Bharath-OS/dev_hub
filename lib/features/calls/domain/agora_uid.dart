import 'dart:convert';

/// Maps a Firebase Auth uid to a stable positive 32-bit Agora RTC uid.
///
/// Uses FNV-1a over UTF-8 bytes so Dart clients (including web) and the Python
/// token function derive the same value. Agora reserves uid `0`; never return it.
int agoraUidFromFirebaseAuth(String firebaseUid) {
  final trimmed = firebaseUid.trim();
  if (trimmed.isEmpty) {
    throw ArgumentError.value(firebaseUid, 'firebaseUid', 'must be non-empty');
  }

  final bytes = utf8.encode(trimmed);
  // BigInt keeps 32-bit masking portable on web (JS ints are IEEE doubles).
  var hash = BigInt.from(0x811c9dc5);
  final prime = BigInt.from(0x01000193);
  final mask32 = BigInt.from(0xffffffff);
  for (final byte in bytes) {
    hash = (hash ^ BigInt.from(byte)) & mask32;
    hash = (hash * prime) & mask32;
  }

  final uid = (hash & BigInt.from(0x7fffffff)).toInt();
  return uid == 0 ? 1 : uid;
}
