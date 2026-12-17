import 'package:equatable/equatable.dart';

enum GitHubAppInstallationStatus {
  notConnected,
  active,
  pendingApproval,
  suspended,
  disconnected,
  pendingNewPermissions,
}

class GitHubAccessibleRepository extends Equatable {
  final int id;
  final String fullName;
  final String name;

  const GitHubAccessibleRepository({
    required this.id,
    required this.fullName,
    required this.name,
  });

  @override
  List<Object?> get props => [id, fullName, name];
}

class GitHubAppInstallationEntity extends Equatable {
  final int? installationId;
  final String accountLogin;
  final String accountType;
  final GitHubAppInstallationStatus status;
  final String repositorySelection;
  final List<GitHubAccessibleRepository> accessibleRepositories;
  final bool pendingNewPermissions;
  final DateTime? updatedAt;

  const GitHubAppInstallationEntity({
    this.installationId,
    this.accountLogin = '',
    this.accountType = '',
    this.status = GitHubAppInstallationStatus.notConnected,
    this.repositorySelection = 'selected',
    this.accessibleRepositories = const [],
    this.pendingNewPermissions = false,
    this.updatedAt,
  });

  bool get isConnectedForSync =>
      status == GitHubAppInstallationStatus.active &&
      installationId != null &&
      !pendingNewPermissions;

  bool canAccessRepository({required String fullName, int? repoId}) {
    if (!isConnectedForSync) return false;
    if (repositorySelection == 'all') return true;
    final normalized = fullName.trim().toLowerCase();
    for (final repo in accessibleRepositories) {
      if (repoId != null && repo.id == repoId) return true;
      if (normalized.isNotEmpty &&
          repo.fullName.trim().toLowerCase() == normalized) {
        return true;
      }
    }
    return false;
  }

  @override
  List<Object?> get props => [
        installationId,
        accountLogin,
        accountType,
        status,
        repositorySelection,
        accessibleRepositories,
        pendingNewPermissions,
        updatedAt,
      ];
}

enum GitHubRepoConnectionStatus {
  connected,
  disconnected,
  noAccess,
  unknown,
}