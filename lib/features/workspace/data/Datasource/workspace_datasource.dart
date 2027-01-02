import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/params/firestore_params.dart';
import 'package:dev_hub/core/utils/firestore_time.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import '../../../../shared/data/datasources/remote/firestore_service.dart';
import '../../domain/entity/workspace_entity.dart';
import '../model/workspace_model.dart';

abstract interface class WorkspaceDataSource {
  Future<WorkspaceModel> createWorkspace(
    WorkspaceParams params, {
    String? avatarUrl,
  });

  Stream<List<WorkspaceEntity>> getWorkspaceStream(String userGithubId);

  Future<void> updateWorkspace(WorkspaceParams params);

  Future<void> deleteWorkspace(String workspaceId) async {}
  Future<void> updateTeamCount({
    required String workspaceId,
    required int increment,
  });

  Future<void> leaveFromWorkspace({
    required String workspaceId,
    required String userId,
  }) async {}
}

class WorkspaceDatasourceImpl implements WorkspaceDataSource {
  final FirestoreService _firestoreService;
  final String collectionPath = 'Workspaces';
  WorkspaceDatasourceImpl({required this._firestoreService});

  @override
  Future<WorkspaceModel> createWorkspace(
    WorkspaceParams params, {
    String? avatarUrl,
  }) async {
    final workspace = WorkspaceModel(
      name: params.name!,
      id: params.id,
      description: params.description ?? '',
      orgId: params.orgId!,
      githubOrgLogin: params.githubOrgLogin!,
      repositoryName: params.repositoryName!,
      avatarUrl: avatarUrl ?? params.avatarUrl,
      adminId: params.adminId!,
      adminUids: params.adminUids,
      memberUids: params.memberUids,
    );
    try {
      final ownerUid = params.ownerFirebaseUid?.trim() ?? '';
      if (ownerUid.isNotEmpty) {
        await _firestoreService.createWorkspaceWithCreatedCount(
          workspaceCollectionPath: collectionPath,
          workspaceId: workspace.id,
          workspaceData: workspace.toMap(),
          ownerFirebaseUid: ownerUid,
        );
      } else {
        await _firestoreService.create(
          FirestoreParams(
            collectionPath: collectionPath,
            id: workspace.id,
            data: workspace.toMap(),
          ),
        );
      }
      return workspace;
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Stream<List<WorkspaceEntity>> _watchByMembershipField(
    String field,
    String userGithubId,
  ) {
    return _firestoreService
        .readAll(
          FirestoreParams(
            collectionPath: collectionPath,
            arrayContainsField: field,
            arrayContainsValue: userGithubId,
            // Membership queries must not order by `Created At`. That needs a
            // composite index the project does not have, and the adminUids
            // listen then fails with failed-precondition.
            orderByField: null,
          ),
        )
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            debugPrint(doc.data().toString());
            return WorkspaceModel.fromFirestore(doc.data());
          }).toList();
        });
  }

  @override
  Stream<List<WorkspaceEntity>> getWorkspaceStream(String userGithubId) {
    late final StreamController<List<WorkspaceEntity>> controller;
    StreamSubscription<List<WorkspaceEntity>>? memberSub;
    StreamSubscription<List<WorkspaceEntity>>? adminSub;
    var memberDocs = <WorkspaceEntity>[];
    var adminDocs = <WorkspaceEntity>[];
    var memberSettled = false;
    var adminSettled = false;
    Object? memberError;
    Object? adminError;

    void emitMerged() {
      if (!memberSettled || !adminSettled) return;
      if (memberError != null && adminError != null) {
        controller.addError(memberError!);
        return;
      }
      final byId = <String, WorkspaceEntity>{};
      if (memberError == null) {
        for (final workspace in memberDocs) {
          byId[workspace.id] = workspace;
        }
      }
      if (adminError == null) {
        for (final workspace in adminDocs) {
          byId[workspace.id] = workspace;
        }
      }
      controller.add(byId.values.toList());
    }

    controller = StreamController<List<WorkspaceEntity>>(
      onListen: () {
        memberSub = _watchByMembershipField('memberUids', userGithubId).listen(
          (docs) {
            memberDocs = docs;
            memberSettled = true;
            memberError = null;
            emitMerged();
          },
          onError: (Object error) {
            memberError = error;
            memberSettled = true;
            emitMerged();
          },
        );
        adminSub = _watchByMembershipField('adminUids', userGithubId).listen(
          (docs) {
            adminDocs = docs;
            adminSettled = true;
            adminError = null;
            emitMerged();
          },
          onError: (Object error) {
            adminError = error;
            adminSettled = true;
            emitMerged();
          },
        );
      },
      onCancel: () async {
        await memberSub?.cancel();
        await adminSub?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> updateWorkspace(WorkspaceParams params) async {
    final updatedWorkspaceMap = <String, dynamic>{
      if (params.name != null) 'Name': params.name,
      if (params.description != null) 'Description': params.description,
      if (params.repositoryName != null)
        'Repository Name': params.repositoryName,
      if (params.avatarUrl != null) 'Avatar Url': params.avatarUrl,
      if (params.announcementPosting != null)
        'announcementPosting': params.announcementPosting,
      'Updated At': firestoreServerTime(),
    };
    try {
      await _firestoreService.update(
        FirestoreParams(
          collectionPath: collectionPath,
          id: params.id,
          data: updatedWorkspaceMap,
        ),
      );
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  @override
  Future<void> deleteWorkspace(String workspaceId) async {
    final wsPath = '$collectionPath/$workspaceId';

    // Team docs (and their Tasks/Messages) are deleted by the repository
    // before this call. Clean remaining workspace-level subcollections.
    await _firestoreService.deleteCollection('$wsPath/Members');
    await _firestoreService.deleteCollection('$wsPath/Milestones');
    await _firestoreService.deleteCollection('$wsPath/Invitations');
    await _firestoreService.deleteCollection('$wsPath/AnnouncementMessages');

    await _firestoreService.delete(
      FirestoreParams(collectionPath: collectionPath, id: workspaceId),
    );
  }

  @override
  Future<void> updateTeamCount({
    required String workspaceId,
    required int increment,
  }) async {
    await _firestoreService.update(
      FirestoreParams(
        collectionPath: collectionPath,
        id: workspaceId,
        data: <String, dynamic>{
          'number of teams': FieldValue.increment(increment),
        },
      ),
    );
  }

  @override
  Future<void> leaveFromWorkspace({
    required String userId,
    required String workspaceId,
  }) async {
    await _firestoreService.update(
      FirestoreParams(
        collectionPath: collectionPath,
        id: workspaceId,
        data: {
          'memberUids': FieldValue.arrayRemove([userId]),
        },
      ),
    );
  }
}
