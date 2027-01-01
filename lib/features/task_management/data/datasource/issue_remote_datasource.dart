import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/params/firestore_params.dart';
import 'package:dev_hub/core/utils/firestore_time.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/shared/data/datasources/remote/firestore_service.dart';

/// Firestore-backed task persistence under
/// `Workspaces/{workspaceId}/Teams/{teamId}/Tasks`.
abstract interface class IssueRemoteDatasource {
  String newTaskId({required String workspaceId, required String teamId});

  Future<IssueModel> createIssue({
    required String workspaceId,
    required String teamId,
    required IssueModel issue,
  });

  Future<IssueModel> updateIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
    required Map<String, dynamic> data,
  });

  Future<void> deleteIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  });

  Future<IssueModel> getIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  });

  Stream<IssueModel?> watchIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  });

  Future<List<IssueModel>> getAllIssues({
    required String workspaceId,
    required String teamId,
  });

  /// Cross-workspace tasks where [githubUsername] is in `assignees`.
  Future<List<IssueModel>> getAssignedIssues({
    required String githubUsername,
  });
}

class IssueRemoteDatasourceImpl implements IssueRemoteDatasource {
  final FirestoreService _databaseService;
  final FirebaseFirestore _firestore;

  IssueRemoteDatasourceImpl(
    this._databaseService, {
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  String _collectionPath(String workspaceId, String teamId) =>
      'Workspaces/$workspaceId/Teams/$teamId/Tasks';

  @override
  String newTaskId({required String workspaceId, required String teamId}) {
    return _firestore.collection(_collectionPath(workspaceId, teamId)).doc().id;
  }

  @override
  Future<IssueModel> createIssue({
    required String workspaceId,
    required String teamId,
    required IssueModel issue,
  }) async {
    try {
      final data = issue.toFirestore();
      // GitHub issue times come from GitHub. Workspace tasks use server time.
      if (!issue.linkedToGitHub || issue.createdAt.trim().isEmpty) {
        data['created_at'] = firestoreServerTime();
      }
      if (!issue.linkedToGitHub || issue.updatedAt.trim().isEmpty) {
        data['updated_at'] = firestoreServerTime();
      }
      await withWriteTimeout(
        () => _databaseService.create(
          FirestoreParams(
            collectionPath: _collectionPath(workspaceId, teamId),
            id: issue.issueId,
            data: data,
          ),
        ),
      );
      return issue;
    } catch (error) {
      throw Exception(error.toString());
    }
  }

  @override
  Future<IssueModel> updateIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
    required Map<String, dynamic> data,
  }) async {
    try {
      final payload = {
        ...data,
        'updated_at': firestoreServerTime(),
      };
      await withWriteTimeout(
        () => _databaseService.update(
          FirestoreParams(
            collectionPath: _collectionPath(workspaceId, teamId),
            id: issueId,
            data: payload,
          ),
        ),
      );
      final updated = await getIssue(
        workspaceId: workspaceId,
        teamId: teamId,
        issueId: issueId,
      );
      return updated;
    } catch (error) {
      throw Exception(error.toString());
    }
  }

  @override
  Future<void> deleteIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) async {
    try {
      await withWriteTimeout(
        () => _databaseService.delete(
          FirestoreParams(
            collectionPath: _collectionPath(workspaceId, teamId),
            id: issueId,
          ),
        ),
      );
    } catch (error) {
      throw Exception(error.toString());
    }
  }

  @override
  Future<IssueModel> getIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) async {
    try {
      final snapshot = await _databaseService.read(
        FirestoreParams(
          collectionPath: _collectionPath(workspaceId, teamId),
          id: issueId,
        ),
      );

      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Issue $issueId not found');
      }
      return IssueModel.fromFirestore(snapshot.data()!);
    } catch (error) {
      throw Exception(error.toString());
    }
  }

  @override
  Stream<IssueModel?> watchIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) {
    return _firestore
        .collection(_collectionPath(workspaceId, teamId))
        .doc(issueId)
        .snapshots()
        .map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return IssueModel.fromFirestore(snap.data()!);
    });
  }

  @override
  Future<List<IssueModel>> getAllIssues({
    required String workspaceId,
    required String teamId,
  }) async {
    try {
      final stream = _databaseService.readAll(
        FirestoreParams(
          collectionPath: _collectionPath(workspaceId, teamId),
          orderByField: null,
        ),
      );
      final snapshot = await stream.first;

      return snapshot.docs
          .map((doc) => IssueModel.fromFirestore(doc.data()))
          .toList();
    } catch (error) {
      throw Exception(error.toString());
    }
  }

  @override
  Future<List<IssueModel>> getAssignedIssues({
    required String githubUsername,
  }) async {
    try {
      final username = githubUsername.trim();
      if (username.isEmpty) return const [];

      final snapshot = await _firestore
          .collectionGroup('Tasks')
          .where('assignees', arrayContains: username)
          .get();

      return snapshot.docs.map((doc) {
        final data = {...doc.data()};
        // Older docs may omit these ids; the path always has them.
        final team = doc.reference.parent.parent;
        final workspace = team?.parent.parent;
        if (team != null && workspace != null && team.parent.id == 'Teams') {
          data['workspaceId'] = workspace.id;
          data['teamId'] = team.id;
          final id = (data['issueId'] ?? data['issue_id'] ?? '').toString();
          if (id.isEmpty) data['issueId'] = doc.id;
        }
        return IssueModel.fromFirestore(data);
      }).toList();
    } catch (error) {
      throw Exception(error.toString());
    }
  }
}
