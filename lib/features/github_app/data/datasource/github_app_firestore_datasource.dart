import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';

abstract interface class GitHubAppFirestoreDatasource {
  Stream<GitHubAppInstallationModel> watchInstallation(String workspaceId);
}

class GitHubAppFirestoreDatasourceImpl implements GitHubAppFirestoreDatasource {
  final FirebaseFirestore _firestore;

  GitHubAppFirestoreDatasourceImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<GitHubAppInstallationModel> watchInstallation(String workspaceId) {
    return _firestore.collection('Workspaces').doc(workspaceId).snapshots().map(
      (snap) {
        if (!snap.exists) return const GitHubAppInstallationModel();
        final data = snap.data() ?? {};
        final raw = data['githubAppInstallation'];
        if (raw is Map<String, dynamic>) {
          return GitHubAppInstallationModel.fromMap(raw);
        }
        if (raw is Map) {
          return GitHubAppInstallationModel.fromMap(
            Map<String, dynamic>.from(raw),
          );
        }
        return const GitHubAppInstallationModel();
      },
    );
  }
}