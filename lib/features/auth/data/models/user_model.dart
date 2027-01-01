import 'package:firebase_auth/firebase_auth.dart';
import 'package:dev_hub/core/utils/firestore_time.dart';
import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  UserModel({
    required super.id,
    required super.githubId,
    required super.githubUsername,
    required super.displayName,
    required super.email,
    required super.createdAt,
    required super.lastSeen,
    super.avatarUrl,
    super.allOrganizations,
    super.ownOrganizations,
    super.currentOrganizationId,
    super.currentOrganizationLogin,
    super.workspaces,
    super.subscription,
    super.fcmToken,
    super.currentRole,
    // super.githubAccessToken,
  });

  factory UserModel.fromRemoteSource({
    required UserCredential credential,
    String? existingDisplayName,
  }) {
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw Exception('Authentication failed');
    }

    UserInfo? githubProvider;
    for (final info in firebaseUser.providerData) {
      if (info.providerId == 'github.com') {
        githubProvider = info;
        break;
      }
    }

    final githubProfile = credential.additionalUserInfo?.profile;
    final githubUsername = _firstNonEmpty([
      credential.additionalUserInfo?.username,
      githubProfile?['login']?.toString(),
      githubProvider?.displayName,
    ]);
    final githubId = _githubIdFrom(
      profileId: githubProfile?['id'],
      providerUid: githubProvider?.uid,
    );

    String displayName;
    if (existingDisplayName != null && existingDisplayName.trim().isNotEmpty) {
      displayName = existingDisplayName;
    } else {
      displayName = _firstNonEmpty([
        firebaseUser.displayName,
        githubProfile?['name']?.toString(),
        githubUsername,
      ]);
    }

    // A GitHub account may have no avatar at all, so photoURL is null in that
    // case. Fall back to the avatar GitHub reports, and finally to an empty
    // string, since the model stores a non-nullable url.
    final avatarUrl = _firstNonEmpty([
      firebaseUser.photoURL,
      githubProvider?.photoURL,
      githubProfile?['avatar_url']?.toString(),
    ]);

    // Multiple Firebase accounts may share an email, so the top-level Firebase
    // email can be empty even after GitHub sign-in succeeds.
    final email = _firstNonEmpty([
      firebaseUser.email,
      githubProvider?.email,
      githubProfile?['email']?.toString(),
    ]);

    return UserModel(
      id: firebaseUser.uid,
      githubId: githubId,
      githubUsername: githubUsername,
      displayName: displayName,
      avatarUrl: avatarUrl,
      email: email,
      // githubAccessToken: credential.credential?.accessToken,
      createdAt: DateTime.now(),
      lastSeen: DateTime.now(),
    );
  }

  static int _githubIdFrom({
    required Object? profileId,
    required String? providerUid,
  }) {
    if (profileId is int && profileId > 0) return profileId;
    final parsedProfile = int.tryParse(profileId?.toString() ?? '');
    if (parsedProfile != null && parsedProfile > 0) return parsedProfile;
    final parsedProvider = int.tryParse(providerUid?.trim() ?? '');
    if (parsedProvider != null && parsedProvider > 0) return parsedProvider;
    return 0;
  }

  /// Returns the first value that is neither null nor blank.
  static String _firstNonEmpty(List<String?> candidates) {
    for (final candidate in candidates) {
      if (candidate != null && candidate.trim().isNotEmpty) {
        return candidate;
      }
    }
    return '';
  }

  @override
  UserModel copyWith({
    String? id,
    int? githubId,
    String? githubUsername,
    String? displayName,
    String? email,
    DateTime? lastSeen,
    String? avatarUrl,
    List<GitHubOrgInfo>? allOrganizations,
    List<GitHubOrgInfo>? ownOrganizations,
    String? currentOrganizationId,
    String? currentOrganizationLogin,
    List<String>? workspaces,
    SubscriptionInfo? subscription,
    String? currentRole,
    String? fcmToken,
    // String? githubAccessToken,
  }) {
    return UserModel(
      id: id ?? super.id,
      githubId: githubId ?? super.githubId,
      githubUsername: githubUsername ?? super.githubUsername,
      displayName: displayName ?? super.displayName,
      email: email ?? super.email,
      createdAt: createdAt,
      lastSeen: lastSeen ?? super.lastSeen,
      avatarUrl: avatarUrl ?? super.avatarUrl,
      allOrganizations: allOrganizations ?? super.allOrganizations,
      ownOrganizations: ownOrganizations ?? super.ownOrganizations,
      currentOrganizationId:
          currentOrganizationId ?? super.currentOrganizationId,
      currentOrganizationLogin:
          currentOrganizationLogin ?? super.currentOrganizationLogin,
      workspaces: workspaces ?? super.workspaces,
      subscription: subscription ?? super.subscription,
      currentRole: currentRole ?? super.currentRole,
      fcmToken: fcmToken ?? super.fcmToken,
      // githubAccessToken: githubAccessToken ?? super.githubAccessToken,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'githubId': githubId,
      'githubUsername': githubUsername,
      'displayName': displayName,
      'email': email,
      'createdAt': createdAt.toIso8601String(),
      'lastSeen': lastSeen.toIso8601String(),
      'avatarUrl': avatarUrl,
      'allOrganizations': allOrganizations?.map((org) => org.toMap()).toList(),
      'ownOrganizations': ownOrganizations?.map((org) => org.toMap()).toList(),
      'currentOrganizationId': currentOrganizationId,
      'currentOrganizationLogin': currentOrganizationLogin,
      'current_role': currentRole,
      'workspaces': workspaces,
      'subscription': subscription?.toMap(),
      'fcmToken': fcmToken,
      // 'githubAccessToken': githubAccessToken,
    };
  }

  /// Fields the signed-in client may write on `Users/{uid}`.
  ///
  /// Omits `subscription` (server-only) and nulls, so a merge write cannot
  /// clear billing fields or reset `workspacesCreatedCount`.
  Map<String, dynamic> toProfileWriteMap({bool stampCreatedAt = true}) {
    return {
      'id': id,
      'githubId': githubId,
      'githubUsername': githubUsername,
      'displayName': displayName,
      'email': email,
      if (stampCreatedAt) 'createdAt': firestoreServerTime(),
      'lastSeen': firestoreServerTime(),
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      if (allOrganizations != null)
        'allOrganizations': allOrganizations!
            .map((org) => org.toMap())
            .toList(),
      if (ownOrganizations != null)
        'ownOrganizations': ownOrganizations!
            .map((org) => org.toMap())
            .toList(),
      if (currentOrganizationId != null)
        'currentOrganizationId': currentOrganizationId,
      if (currentOrganizationLogin != null)
        'currentOrganizationLogin': currentOrganizationLogin,
      if (currentRole != null) 'current_role': currentRole,
      if (fcmToken != null && fcmToken!.isNotEmpty) 'fcmToken': fcmToken,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id']?.toString() ?? '',
      githubId: map['githubId'] is int
          ? map['githubId']
          : (int.tryParse(map['githubId']?.toString() ?? '0') ?? 0),
      githubUsername: map['githubUsername'] ?? map['login'] ?? '',
      displayName: map['displayName'] ?? map['login'] ?? '',
      email: map['email'] ?? '',
      createdAt: readFirestoreDateTime(map['createdAt']) ?? DateTime.now(),
      lastSeen: readFirestoreDateTime(map['lastSeen']) ?? DateTime.now(),
      avatarUrl: map['avatarUrl'] ?? map['avatar_url'],
      allOrganizations: (map['allOrganizations'] as List<dynamic>?)
          ?.map((org) => GitHubOrgInfo.fromMap(org as Map<String, dynamic>))
          .toList(),
      ownOrganizations: (map['ownOrganizations'] as List<dynamic>?)
          ?.map((org) => GitHubOrgInfo.fromMap(org as Map<String, dynamic>))
          .toList(),
      currentOrganizationId: map['currentOrganizationId']?.toString(),
      currentOrganizationLogin: map['currentOrganizationLogin']?.toString(),
      workspaces:
          (map['workspaces'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      subscription: map['subscription'] != null
          ? SubscriptionInfo.fromMap(
              map['subscription'] as Map<String, dynamic>,
            )
          : null,
      currentRole: map['current_role'],
      fcmToken: map['fcmToken'] as String?,
    );
  }
}
