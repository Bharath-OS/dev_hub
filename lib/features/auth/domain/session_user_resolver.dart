import 'package:dev_hub/features/auth/data/models/user_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// GitHub-linked identity from Firebase Auth [UserInfo] / provider data.
class GitHubProviderSnapshot {
  final String uid;
  final String? displayName;
  final String? email;
  final String? photoUrl;

  const GitHubProviderSnapshot({
    required this.uid,
    this.displayName,
    this.email,
    this.photoUrl,
  });

  factory GitHubProviderSnapshot.fromUserInfo(UserInfo info) {
    return GitHubProviderSnapshot(
      uid: info.uid ?? '',
      displayName: info.displayName,
      email: info.email,
      photoUrl: info.photoURL,
    );
  }
}

/// Restores GitHub profile fields for a signed-in Firebase user on cold start.
class SessionUserResolver {
  SessionUserResolver._();

  static const String githubProviderId = 'github.com';

  static int? parseGitHubNumericId(String? uid) {
    if (uid == null || uid.trim().isEmpty) return null;
    final parsed = int.tryParse(uid.trim());
    if (parsed == null || parsed <= 0) return null;
    return parsed;
  }

  static GitHubProviderSnapshot? githubProviderFrom(User firebaseUser) {
    for (final info in firebaseUser.providerData) {
      if (info.providerId == githubProviderId) {
        return GitHubProviderSnapshot.fromUserInfo(info);
      }
    }
    return null;
  }

  static UserModel enrichWithGitHubProvider(
    UserModel user,
    GitHubProviderSnapshot? provider,
  ) {
    if (provider == null) return user;

    final githubId = user.githubId > 0
        ? user.githubId
        : (parseGitHubNumericId(provider.uid) ?? user.githubId);

    final githubUsername = user.githubUsername.trim().isNotEmpty
        ? user.githubUsername
        : (provider.displayName?.trim() ?? '');

    final displayName = _resolvedDisplayName(
      stored: user.displayName,
      providerLogin: provider.displayName,
      githubUsername: githubUsername,
    );

    final email = user.email.trim().isNotEmpty
        ? user.email
        : (provider.email?.trim() ?? user.email);

    final avatar = (user.avatarUrl?.trim().isNotEmpty ?? false)
        ? user.avatarUrl
        : provider.photoUrl;

    return user.copyWith(
      githubId: githubId,
      githubUsername: githubUsername,
      displayName: displayName,
      email: email,
      avatarUrl: avatar,
    );
  }

  static UserModel userModelFromFirebaseProfile({
    required String firebaseUid,
    required GitHubProviderSnapshot provider,
    String? firebaseEmail,
    String? firebaseDisplayName,
    String? firebasePhotoUrl,
  }) {
    final githubId = parseGitHubNumericId(provider.uid) ?? 0;
    final login = provider.displayName?.trim() ?? '';
    return UserModel(
      id: firebaseUid,
      githubId: githubId,
      githubUsername: login,
      displayName: firebaseDisplayName?.trim().isNotEmpty == true
          ? firebaseDisplayName!.trim()
          : login,
      email: firebaseEmail?.trim().isNotEmpty == true
          ? firebaseEmail!.trim()
          : (provider.email?.trim() ?? ''),
      avatarUrl: firebasePhotoUrl?.trim().isNotEmpty == true
          ? firebasePhotoUrl
          : provider.photoUrl,
      createdAt: DateTime.now(),
      lastSeen: DateTime.now(),
    );
  }

  static bool _isPlaceholderDisplayName(String value) {
    return value.trim().toLowerCase() == 'guest';
  }

  static String _resolvedDisplayName({
    required String stored,
    required String? providerLogin,
    required String githubUsername,
  }) {
    final trimmedStored = stored.trim();
    if (trimmedStored.isNotEmpty && !_isPlaceholderDisplayName(trimmedStored)) {
      return trimmedStored;
    }
    final login = providerLogin?.trim();
    if (login != null && login.isNotEmpty) return login;
    final handle = githubUsername.trim();
    if (handle.isNotEmpty) return handle;
    return trimmedStored;
  }

  static bool needsGitHubFieldsPersisted(UserModel before, UserModel after) {
    return before.githubId != after.githubId ||
        before.githubUsername != after.githubUsername ||
        (before.displayName.trim().isEmpty &&
            after.displayName.trim().isNotEmpty) ||
        (before.email.trim().isEmpty && after.email.trim().isNotEmpty);
  }
}
