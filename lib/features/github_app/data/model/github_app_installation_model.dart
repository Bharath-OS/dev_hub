import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';

class GitHubAppInstallationModel extends GitHubAppInstallationEntity {
  const GitHubAppInstallationModel({
    super.installationId,
    super.accountLogin,
    super.accountType,
    super.status,
    super.repositorySelection,
    super.accessibleRepositories,
    super.pendingNewPermissions,
    super.updatedAt,
  });

  factory GitHubAppInstallationModel.fromMap(Map<String, dynamic>? raw) {
    if (raw == null || raw.isEmpty) {
      return const GitHubAppInstallationModel();
    }
    final reposRaw = raw['accessibleRepositories'];
    final repos = <GitHubAccessibleRepository>[];
    if (reposRaw is List) {
      for (final item in reposRaw) {
        if (item is! Map) continue;
        final id = _readInt(item['id']);
        if (id == null) continue;
        repos.add(
          GitHubAccessibleRepository(
            id: id,
            fullName: '${item['fullName'] ?? ''}',
            name: '${item['name'] ?? ''}',
          ),
        );
      }
    }
    final pending = raw['pendingNewPermissions'] == true;
    final status = _parseStatus('${raw['status'] ?? ''}', pending: pending);
    DateTime? updatedAt;
    final updatedRaw = raw['updatedAt'];
    if (updatedRaw is String && updatedRaw.isNotEmpty) {
      updatedAt = DateTime.tryParse(updatedRaw);
    }
    return GitHubAppInstallationModel(
      installationId: _readInt(raw['installationId']),
      accountLogin: '${raw['accountLogin'] ?? ''}',
      accountType: '${raw['accountType'] ?? ''}',
      status: status,
      repositorySelection: '${raw['repositorySelection'] ?? 'selected'}',
      accessibleRepositories: repos,
      pendingNewPermissions: pending,
      updatedAt: updatedAt,
    );
  }

  static GitHubAppInstallationStatus _parseStatus(
    String value, {
    required bool pending,
  }) {
    if (pending && value == 'active') {
      return GitHubAppInstallationStatus.pendingNewPermissions;
    }
    switch (value) {
      case 'active':
        return GitHubAppInstallationStatus.active;
      case 'pending_approval':
        return GitHubAppInstallationStatus.pendingApproval;
      case 'suspended':
        return GitHubAppInstallationStatus.suspended;
      case 'disconnected':
        return GitHubAppInstallationStatus.disconnected;
      default:
        return GitHubAppInstallationStatus.notConnected;
    }
  }

  static int? _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}

GitHubRepoConnectionStatus parseRepoConnectionStatus(String? raw) {
  switch ((raw ?? '').trim().toLowerCase()) {
    case 'connected':
      return GitHubRepoConnectionStatus.connected;
    case 'disconnected':
      return GitHubRepoConnectionStatus.disconnected;
    case 'no_access':
      return GitHubRepoConnectionStatus.noAccess;
    default:
      return GitHubRepoConnectionStatus.unknown;
  }
}
