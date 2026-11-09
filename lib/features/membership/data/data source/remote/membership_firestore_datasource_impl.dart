import 'dart:async';

import 'package:dev_hub/core/params/firestore_params.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_firestore_datasource.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/shared/data/datasources/remote/firestore_service.dart';
import '../../model/member_model.dart';

class MembershipFirestoreDatasourceImpl
    implements MembershipFirestoreDatasource {
  final FirestoreService _firestoreService;

  MembershipFirestoreDatasourceImpl({required this._firestoreService});

  @override
  Future<MemberModel> addMember(MemberModel member) async {
    try {
      final params = FirestoreParams(
        collectionPath: "Workspaces/${member.workspaceId}/Members",
        id: member.uid,
        data: member.toMap(),
      );
      await _firestoreService.create(params);
      // Keep the workspace's memberUids index in sync so the new member can
      // list the workspace via the memberUids array-contains query.
      await _firestoreService.addToArray(
        FirestoreParams(collectionPath: "Workspaces", id: member.workspaceId),
        array: 'memberUids',
        value: member.uid,
      );
      return member.copyWith(joinedAt: DateTime.now());
    } catch (error) {
      throw Exception(error.toString());
    }
  }

  @override
  Future<Stream<List<MemberEntity>>> getMembers(String workspaceId) async {
    // Members docs use `joined_at`, not workspace `Created At`.
    final stream = _firestoreService.readAll(
      FirestoreParams(
        collectionPath: "Workspaces/$workspaceId/Members",
        orderByField: null,
      ),
    );
    return stream.map((snapshot) {
      return snapshot.docs.map((doc) {
        return MemberModel.fromFirestore(
          data: doc.data(),
          uid: doc.id,
          workspaceId: workspaceId,
        );
      }).toList();
    });
  }

  @override
  Future<MemberModel?> findMemberByUsername({
    required String workspaceId,
    required String username,
  }) async {
    try {
      final snapshot = await _firestoreService
          .readAll(
            FirestoreParams(
              collectionPath: "Workspaces/$workspaceId/Members",
              queryField: 'login',
              queryValue: username,
              orderByField: null,
            ),
          )
          .first;
      final doc = snapshot.docs.isEmpty ? null : snapshot.docs.first;
      if (doc == null) return null;
      final data = doc.data();
      final storedWorkspaceId = (data['workspace_id'] ?? workspaceId) as String;
      final joinedAtRaw = data['joined_at'] as String?;
      return MemberModel(
        uid: doc.id,
        memberName: (data['member_name'] ?? data['login'] ?? '') as String,
        memberEmail: (data['email'] ?? '') as String,
        memberAvatarUrl: (data['avatar_url'] ?? '') as String,
        role: (data['role'] ?? '') as String,
        joinedAt: joinedAtRaw != null
            ? DateTime.tryParse(joinedAtRaw) ?? DateTime.now()
            : DateTime.now(),
        githubUsername: (data['login'] ?? '') as String,
        workspaceId: storedWorkspaceId,
        invitedBy: (data['invited_by'] as String?),
      );
    } catch (error) {
      return null;
    }
  }

  @override
  Future<void> updateMemberRole({
    required String workspaceId,
    required String uid,
    required String role,
  }) async {
    await _firestoreService.update(
      FirestoreParams(
        collectionPath: "Workspaces/$workspaceId/Members",
        id: uid,
        data: {'role': role},
      ),
    );
  }

  @override
  Future<int> removeMemberFromAllWorkspaces({required String username}) {
    return _firestoreService.deleteWhereInCollectionGroup(
      collection: 'Members',
      field: 'login',
      value: username,
    );
  }

  @override
  Future<void> addMemberIdToTeam({
    required String workspaceId,
    required String teamId,
    required String memberGithubId,
    required bool isTeamLead,
  }) async {
    final teamPath = 'Workspaces/$workspaceId/Teams';
    final snap = await _firestoreService.read(
      FirestoreParams(collectionPath: teamPath, id: teamId),
    );
    final data = snap.data() ?? <String, dynamic>{};
    // Prefer `member ids`; fall back to legacy `members` (usernames) for count.
    final memberList = (data['member ids'] as List?) ??
        (data['members'] as List?) ??
        const [];
    final alreadyOnTeam = memberList
        .map((e) => e.toString())
        .contains(memberGithubId);
    final current = (data['members count'] as num?)?.toInt() ??
        (data['members_count'] as num?)?.toInt() ??
        memberList.length;

    await _firestoreService.addToArray(
      FirestoreParams(collectionPath: teamPath, id: teamId),
      array: 'member ids',
      value: memberGithubId,
    );
    if (isTeamLead) {
      await _firestoreService.addToArray(
        FirestoreParams(collectionPath: teamPath, id: teamId),
        array: 'team lead ids',
        value: memberGithubId,
      );
    }
    if (!alreadyOnTeam) {
      await _firestoreService.update(
        FirestoreParams(
          collectionPath: teamPath,
          id: teamId,
          data: {
            'members count': current + 1,
            'updated at': DateTime.now().toIso8601String(),
          },
        ),
      );
    }
  }

  String _teamMembersPath(String workspaceId, String teamId) =>
      'Workspaces/$workspaceId/Teams/$teamId/Members';

  @override
  Future<MemberModel> addTeamMemberDocument({
    required String workspaceId,
    required String teamId,
    required MemberModel member,
  }) async {
    await _firestoreService.create(
      FirestoreParams(
        collectionPath: _teamMembersPath(workspaceId, teamId),
        id: member.uid,
        data: {
          ...member.toMap(),
          'team_id': teamId,
        },
      ),
    );
    return member;
  }

  @override
  Future<bool> teamMemberDocumentExists({
    required String workspaceId,
    required String teamId,
    required String memberUid,
  }) async {
    final snap = await _firestoreService.read(
      FirestoreParams(
        collectionPath: _teamMembersPath(workspaceId, teamId),
        id: memberUid,
      ),
    );
    return snap.exists;
  }

  @override
  Future<Stream<List<MemberEntity>>> getTeamMembers({
    required String workspaceId,
    required String teamId,
  }) async {
    // Team Members docs use `joined_at`, not workspace `Created At`.
    // Default orderBy would drop every doc that lacks that field.
    final stream = _firestoreService.readAll(
      FirestoreParams(
        collectionPath: _teamMembersPath(workspaceId, teamId),
        orderByField: null,
      ),
    );
    return stream.map((snapshot) {
      final members = snapshot.docs
          .map(
            (doc) => MemberModel.fromFirestore(
              data: doc.data(),
              uid: doc.id,
              workspaceId: workspaceId,
            ),
          )
          .toList();
      members.sort((a, b) => b.joinedAt.compareTo(a.joinedAt));
      return members;
    });
  }

  @override
  Future<void> removeMemberFromTeam({
    required String workspaceId,
    required String teamId,
    required String memberUid,
    required String username,
  }) async {
    final teamPath = 'Workspaces/$workspaceId/Teams';
    await _firestoreService.delete(
      FirestoreParams(
        collectionPath: _teamMembersPath(workspaceId, teamId),
        id: memberUid,
      ),
    );
    // Canonical index: GitHub id. Also strip legacy username entries.
    for (final value in {memberUid, username}) {
      if (value.isEmpty) continue;
      await _firestoreService.removeFromArray(
        FirestoreParams(collectionPath: teamPath, id: teamId),
        array: 'member ids',
        value: value,
      );
      await _firestoreService.removeFromArray(
        FirestoreParams(collectionPath: teamPath, id: teamId),
        array: 'members',
        value: value,
      );
      await _firestoreService.removeFromArray(
        FirestoreParams(collectionPath: teamPath, id: teamId),
        array: 'team lead ids',
        value: value,
      );
      await _firestoreService.removeFromArray(
        FirestoreParams(collectionPath: teamPath, id: teamId),
        array: 'team leads',
        value: value,
      );
    }

    final snap = await _firestoreService.read(
      FirestoreParams(collectionPath: teamPath, id: teamId),
    );
    final data = snap.data() ?? <String, dynamic>{};
    final current = (data['members count'] as num?)?.toInt() ??
        (data['members_count'] as num?)?.toInt() ??
        0;
    await _firestoreService.update(
      FirestoreParams(
        collectionPath: teamPath,
        id: teamId,
        data: {
          'members count': current > 0 ? current - 1 : 0,
          'updated at': DateTime.now().toIso8601String(),
        },
      ),
    );
  }

  @override
  Future<void> updateTeamMemberRole({
    required String workspaceId,
    required String teamId,
    required String memberUid,
    required String role,
    required bool isTeamLead,
  }) async {
    final teamPath = 'Workspaces/$workspaceId/Teams';
    await _firestoreService.update(
      FirestoreParams(
        collectionPath: _teamMembersPath(workspaceId, teamId),
        id: memberUid,
        data: {'role': role},
      ),
    );
    if (isTeamLead) {
      await _firestoreService.addToArray(
        FirestoreParams(collectionPath: teamPath, id: teamId),
        array: 'team lead ids',
        value: memberUid,
      );
    } else {
      await _firestoreService.removeFromArray(
        FirestoreParams(collectionPath: teamPath, id: teamId),
        array: 'team lead ids',
        value: memberUid,
      );
      // Clean legacy username-based lead entries if any remain under old key.
      await _firestoreService.removeFromArray(
        FirestoreParams(collectionPath: teamPath, id: teamId),
        array: 'team leads',
        value: memberUid,
      );
    }
  }
}
