/// Maps Firebase Auth uid to a stable positive Agora RTC uid.
int agoraUidFromFirebaseAuth(String firebaseUid) {
  return firebaseUid.hashCode & 0x7fffffff;
}