import 'package:dev_hub/core/utils/firestore_time.dart';

class UserEntity {
  final String id; // Firebase Auth UID
  final int githubId; // GitHub numeric ID
  final String githubUsername; // GitHub login handle
  final String displayName; // GitHub display name
  final String email; // GitHub primary email
  final DateTime createdAt; // account creation time
  final DateTime lastSeen; // last active time
  final String? avatarUrl; // GitHub profile picture
  /// Every GitHub organization this account belongs to, admin or member.
  final List<GitHubOrgInfo>? allOrganizations;

  /// Organizations where this account is an admin or owner.
  final List<GitHubOrgInfo>? ownOrganizations;
  final String? currentOrganizationId; // selected org ID
  final String? currentOrganizationLogin; // selected org login
  /// Role in the currently selected GitHub organization
  /// (`admin` / `owner` / `member`). Not a repository or team role.
  final String? currentRole;
  final List<String> workspaces; // ids of workspaces the user can access
  final SubscriptionInfo? subscription; // subscription state
  final String? fcmToken; // device push token
  // final String? githubAccessToken; // GitHub OAuth access token

  UserEntity({
    required this.id,
    required this.githubId,
    required this.githubUsername,
    required this.displayName,
    required this.avatarUrl,
    required this.email,
    this.allOrganizations,
    this.ownOrganizations,
    this.currentOrganizationId,
    this.currentOrganizationLogin,
    this.currentRole,
    this.workspaces = const [],
    required this.subscription,
    this.fcmToken,
    required this.createdAt,
    required this.lastSeen,
  });

  UserEntity copyWith({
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
    String? currentRole,
    List<String>? workspaces,
    SubscriptionInfo? subscription,
    String? fcmToken,
    // String? githubAccessToken,
  }) {
    return UserEntity(
      id: id ?? this.id,
      githubId: githubId ?? this.githubId,
      githubUsername: githubUsername ?? this.githubUsername,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      lastSeen: lastSeen ?? this.lastSeen,
      createdAt: createdAt,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      allOrganizations: allOrganizations ?? this.allOrganizations,
      ownOrganizations: ownOrganizations ?? this.ownOrganizations,
      currentOrganizationId:
          currentOrganizationId ?? this.currentOrganizationId,
      currentOrganizationLogin:
          currentOrganizationLogin ?? this.currentOrganizationLogin,
      workspaces: workspaces ?? this.workspaces,
      subscription: subscription ?? this.subscription,
      fcmToken: fcmToken ?? this.fcmToken,
      currentRole: currentRole ?? this.currentRole,
      // githubAccessToken: githubAccessToken ?? this.githubAccessToken,
    );
  }
}

class GitHubOrgInfo {
  final String id;
  final String login;
  final String avatarUrl;
  final String? role; // owner/admin/member
  final String? state;

  GitHubOrgInfo({
    required this.id,
    required this.login,
    required this.avatarUrl,
    this.role,
    this.state,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'login': login,
      'avatarUrl': avatarUrl,
      'role': role,
      'state': state,
    };
  }

  factory GitHubOrgInfo.fromMap(Map<String, dynamic> map) {
    return GitHubOrgInfo(
      id: map['id']?.toString() ?? '',
      login: map['login'] as String,
      avatarUrl:
          map['avatarUrl'] as String? ?? map['avatar_url'] as String? ?? '',
      role: map['role'] as String?,
      state: map['state'] as String?,
    );
  }
}

class SubscriptionInfo {
  final String plan; // free/pro
  final String? razorpaySubscriptionId;
  final String? razorpayPlanId;
  final String? period;
  final String? razorpayCustomerId;
  final String status; // active/cancelled/expired
  final DateTime? renewsAt;
  final DateTime? startedAt;
  final DateTime? cancelledAt;
  final DateTime? accessUntil;
  final bool cancelAtPeriodEnd;

  SubscriptionInfo({
    required this.plan,
    this.razorpaySubscriptionId,
    this.razorpayPlanId,
    this.period,
    this.razorpayCustomerId,
    required this.status,
    this.renewsAt,
    this.startedAt,
    this.cancelledAt,
    this.accessUntil,
    this.cancelAtPeriodEnd = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'plan': plan,
      'razorpaySubscriptionId': razorpaySubscriptionId,
      'razorpayPlanId': razorpayPlanId,
      'period': period,
      'razorpayCustomerId': razorpayCustomerId,
      'status': status,
      'renewsAt': renewsAt?.toIso8601String(),
      'startedAt': startedAt?.toIso8601String(),
      'cancelledAt': cancelledAt?.toIso8601String(),
      'accessUntil': accessUntil?.toIso8601String(),
      'cancelAtPeriodEnd': cancelAtPeriodEnd,
    };
  }

  factory SubscriptionInfo.fromMap(Map<String, dynamic> map) {
    return SubscriptionInfo(
      plan: map['plan']?.toString().trim().isNotEmpty == true
          ? map['plan'].toString().trim()
          : 'free',
      razorpaySubscriptionId: map['razorpaySubscriptionId']?.toString(),
      razorpayPlanId: map['razorpayPlanId']?.toString(),
      period: map['period']?.toString(),
      razorpayCustomerId: map['razorpayCustomerId']?.toString(),
      status: map['status']?.toString().trim().isNotEmpty == true
          ? map['status'].toString().trim()
          : 'active',
      renewsAt: readFirestoreDateTime(map['renewsAt']),
      startedAt: readFirestoreDateTime(map['startedAt']),
      cancelledAt: readFirestoreDateTime(map['cancelledAt']),
      accessUntil: readFirestoreDateTime(map['accessUntil']),
      cancelAtPeriodEnd: map['cancelAtPeriodEnd'] == true,
    );
  }
}
