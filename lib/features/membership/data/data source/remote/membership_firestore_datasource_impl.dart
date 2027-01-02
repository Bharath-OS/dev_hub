import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/core/utils/firestore_time.dart';
import 'package:dev_hub/core/params/firestore_params.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_firestore_datasource.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/shared/data/datasources/remote/firestore_service.dart';
import '../../model/member_model.dart';

class MembershipFirestoreDatasourceImpl
    implements MembershipFirestoreDatasource {
  final FirestoreService _firestoreService;

  MembershipFirestoreDatasourceImpl({required this._firestoreService});

  String _membersPath(String workspaceId) => 'Workspaces/$workspaceId/Members';

  String _teamsPath(String workspaceId) => 'Workspaces/$workspaceId/Teams';

  @override
  Future<MemberModel> upsertWorkspaceMember({
    required MemberModel member,
    String? teamId,
    String? teamRole,
  }) async {
    try {
      final existing = await findMemberByUid(
        workspaceId: member.workspaceId,
        uid: member.uid,
      );

      final mergedTeamIds = <String>{
        ...?existing?.teamIds,
        ...member.teamIds,
        if (teamId != null && teamId.isNotEmpty) teamId,
      }.toList();

      final mergedRoles = <String, String>{
        ...?existing?.teamRoles,
        ...member.teamRoles,
      };
      if (teamId != null && teamId.isNotEmpty) {
        final roleLabel =
            (teamRole != null && teamRole.isNotEmpty) ? teamRole : member.role;
        if (roleLabel.isNotEmpty) {
          mergedRoles[teamId] = roleLabel;
        }
      }

      final legacyRole = teamId != null &&
              teamId.isNotEmpty &&
              mergedRoles[teamId] != null
          ? mergedRoles[teamId]!
          : (member.role.isNotEmpty
                ? member.role
                : (existing?.role ?? ''));

      final upserted = MemberModel(
        uid: member.uid,
        workspaceId: member.workspaceId,
        memberName: member.memberName.isNotEmpty
            ? member.memberName
            : (existing?.memberName ?? ''),
        memberEmail: member.memberEmail.isNotEmpty
            ? member.memberEmail
            : (existing?.memberEmail ?? ''),
        memberAvatarUrl: member.memberAvatarUrl.isNotEmpty
            ? member.memberAvatarUrl
            : (existing?.memberAvatarUrl ?? ''),
        role: legacyRole,
        joinedAt: existing?.joinedAt ?? member.joinedAt,
        githubUsername: member.githubUsername.isNotEmpty
            ? member.githubUsername
            : (existing?.githubUsername ?? ''),
        invitedBy: member.invitedBy ?? existing?.invitedBy,
        teamIds: mergedTeamIds,
        teamRoles: mergedRoles,
      );

      final memberData = upserted.toMap();
      if (existing != null) {
        // Keep the original join time. A later team add must not restamp it.
        memberData['joined_at'] = Timestamp.fromDate(existing.joinedAt);
      }

      await _firestoreService.create(
        FirestoreParams(
          collectionPath: _membersPath(member.workspaceId),
          id: member.uid,
          data: memberData,
        ),
      );

      // Merge create above overwrites; use set-merge via addToArray for uid index.
      await _firestoreService.addToArray(
        FirestoreParams(
          collectionPath: 'Workspaces',
          id: member.workspaceId,
        ),
        array: 'memberUids',
        value: member.uid,
      );

      if (teamId != null && teamId.isNotEmpty) {
        await _firestoreService.addToArray(
          FirestoreParams(
            collectionPath: _membersPath(member.workspaceId),
            id: member.uid,
          ),
          array: 'team_ids',
          value: teamId,
        );
      }

      return upserted;
    } catch (error) {
      throw Exception(error.toString());
    }
  }

  @override
  Future<Stream<List<MemberEntity>>> getMembers(String workspaceId) async {
    // Members docs use `joined_at`, not workspace `Created At`.
    final stream = _firestoreService.readAll(
      FirestoreParams(
        collectionPath: _membersPath(workspaceId),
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
              collectionPath: _membersPath(workspaceId),
              queryField: 'login',
              queryValue: username,
              orderByField: null,
            ),
          )
          .first;
      final doc = snapshot.docs.isEmpty ? null : snapshot.docs.first;
      if (doc == null) return null;
      return MemberModel.fromFirestore(
        data: doc.data(),
        uid: doc.id,
        workspaceId: workspaceId,
      );
    } catch (error) {
      return null;
    }
  }

  @override
  Future<MemberModel?> findMemberByUid({
    required String workspaceId,
    required String uid,
  }) async {
    try {
      final snap = await _firestoreService.read(
        FirestoreParams(
          collectionPath: _membersPath(workspaceId),
          id: uid,
        ),
      );
      if (!snap.exists || snap.data() == null) return null;
      return MemberModel.fromFirestore(
        data: snap.data()!,
        uid: uid,
        workspaceId: workspaceId,
      );
    } catch (_) {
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
        collectionPath: _membersPath(workspaceId),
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
    final teamPath = _teamsPath(workspaceId);
    final snap = await _firestoreService.read(
      FirestoreParams(collectionPath: teamPath, id: teamId),
    );
    final data = snap.data() ?? <String, dynamic>{};
    // Prefer `member ids`; fall back to legacy `members` (usernames) for count.
    final memberList = (data['member ids'] as List?) ??
        (data['members'] as List?) ??
        const [];
    final alreadyOnTeam =
        memberList.map((e) => e.toString()).contains(memberGithubId);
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
            'updated at': firestoreServerTime(),
          },
        ),
      );
    }
    if (isTeamLead) {
      await syncWorkspaceTeamLeadIds(workspaceId: workspaceId);
    }
  }

  @override
  Future<void> syncWorkspaceTeamLeadIds({required String workspaceId}) async {
    final teamsSnap = await _firestoreService
        .readAll(
          FirestoreParams(
            collectionPath: _teamsPath(workspaceId),
            orderByField: null,
          ),
        )
        .first;
    final leads = <String>{};
    for (final doc in teamsSnap.docs) {
      final raw = doc.data()['team lead ids'];
      if (raw is! List) continue;
      for (final value in raw) {
        final id = value.toString().trim();
        if (id.isNotEmpty) leads.add(id);
      }
    }
    final ordered = leads.toList()..sort();
    await _firestoreService.update(
      FirestoreParams(
        collectionPath: 'Workspaces',
        id: workspaceId,
        data: {'teamLeadIds': ordered},
      ),
    );
  }

  @override
  Future<bool> workspaceMemberOnTeam({
    required String workspaceId,
    required String teamId,
    required String memberUid,
  }) async {
    final member = await findMemberByUid(
      workspaceId: workspaceId,
      uid: memberUid,
    );
    return member?.teamIds.contains(teamId) ?? false;
  }

  @override
  Future<Stream<List<MemberEntity>>> getTeamMembers({
    required String workspaceId,
    required String teamId,
  }) async {
    final stream = _firestoreService.readAll(
      FirestoreParams(
        collectionPath: _membersPath(workspaceId),
        arrayContainsField: 'team_ids',
        arrayContainsValue: teamId,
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
    final teamPath = _teamsPath(workspaceId);
    final existing = await findMemberByUid(
      workspaceId: workspaceId,
      uid: memberUid,
    );

    if (existing != null) {
      final remainingTeamIds =
          existing.teamIds.where((id) => id != teamId).toList();
      final remainingRoles = Map<String, String>.from(existing.teamRoles)
        ..remove(teamId);

      if (remainingTeamIds.isEmpty) {
        await _firestoreService.delete(
          FirestoreParams(
            collectionPath: _membersPath(workspaceId),
            id: memberUid,
          ),
        );
        await _firestoreService.removeFromArray(
          FirestoreParams(collectionPath: 'Workspaces', id: workspaceId),
          array: 'memberUids',
          value: memberUid,
        );
      } else {
        await _firestoreService.update(
          FirestoreParams(
            collectionPath: _membersPath(workspaceId),
            id: memberUid,
            data: {
              'team_ids': remainingTeamIds,
              'team_roles': remainingRoles,
              'role': remainingRoles[remainingTeamIds.first] ?? existing.role,
            },
          ),
        );
      }
    }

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
          'updated at': firestoreServerTime(),
        },
      ),
    );
    await syncWorkspaceTeamLeadIds(workspaceId: workspaceId);
  }

  @override
  Future<void> removeMemberFromWorkspace({
    required String workspaceId,
    required String memberUid,
    required String username,
  }) async {
    var member = await findMemberByUid(
      workspaceId: workspaceId,
      uid: memberUid,
    );
    member ??= await findMemberByUsername(
      workspaceId: workspaceId,
      username: username,
    );

    final resolvedUid = (member?.uid.isNotEmpty ?? false)
        ? member!.uid
        : memberUid;
    final resolvedUsername = (member?.githubUsername.isNotEmpty ?? false)
        ? member!.githubUsername
        : username;
    final teamIds = <String>{...?member?.teamIds};

    // If team_ids is empty/stale, find teams that still list this member.
    if (teamIds.isEmpty) {
      try {
        final teamsSnap = await _firestoreService
            .readAll(
              FirestoreParams(
                collectionPath: _teamsPath(workspaceId),
                orderByField: null,
              ),
            )
            .first;
        List<String> asStrings(dynamic value) {
          if (value is! List) return const [];
          return value
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }

        for (final doc in teamsSnap.docs) {
          final data = doc.data();
          final ids = <String>{
            ...asStrings(data['member ids']),
            ...asStrings(data['members']),
            ...asStrings(data['team lead ids']),
            ...asStrings(data['team leads']),
          };
          final needles = {
            resolvedUid,
            memberUid,
            resolvedUsername,
            username,
          }.where((e) => e.isNotEmpty).map((e) => e.toLowerCase()).toSet();
          final hit = ids.any((id) => needles.contains(id.toLowerCase()));
          if (hit) teamIds.add(doc.id);
        }
      } catch (_) {
        // Keep empty — still delete Members doc + workspace index below.
      }
    }

    for (final teamId in List<String>.from(teamIds)) {
      await removeMemberFromTeam(
        workspaceId: workspaceId,
        teamId: teamId,
        memberUid: resolvedUid,
        username: resolvedUsername,
      );
    }

    // removeMemberFromTeam already deletes the Members doc when the last team
    // is removed. Ensure cleanup if the member had no team_ids or the doc
    // remains for any reason.
    final stillThere = await findMemberByUid(
      workspaceId: workspaceId,
      uid: resolvedUid,
    );
    if (stillThere != null) {
      await _firestoreService.delete(
        FirestoreParams(
          collectionPath: _membersPath(workspaceId),
          id: resolvedUid,
        ),
      );
    }

    for (final value in {resolvedUid, memberUid, resolvedUsername, username}) {
      if (value.isEmpty) continue;
      await _firestoreService.removeFromArray(
        FirestoreParams(collectionPath: 'Workspaces', id: workspaceId),
        array: 'memberUids',
        value: value,
      );
    }
  }

  @override
  Future<void> updateTeamMemberRole({
    required String workspaceId,
    required String teamId,
    required String memberUid,
    required String role,
    required bool isTeamLead,
  }) async {
    final teamPath = _teamsPath(workspaceId);
    final existing = await findMemberByUid(
      workspaceId: workspaceId,
      uid: memberUid,
    );
    final roles = Map<String, String>.from(existing?.teamRoles ?? const {})
      ..[teamId] = role;

    await _firestoreService.update(
      FirestoreParams(
        collectionPath: _membersPath(workspaceId),
        id: memberUid,
        data: {
          'role': role,
          'team_roles': roles,
          if (existing != null && !existing.teamIds.contains(teamId))
            'team_ids': FieldValue.arrayUnion([teamId]),
        },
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
      await _firestoreService.removeFromArray(
        FirestoreParams(collectionPath: teamPath, id: teamId),
        array: 'team leads',
        value: memberUid,
      );
    }
    await syncWorkspaceTeamLeadIds(workspaceId: workspaceId);
  }

  @override
  Future<int> reconcileWorkspaceMembersFromTeams({
    required String workspaceId,
  }) async {
    final teamsSnap = await _firestoreService
        .readAll(
          FirestoreParams(
            collectionPath: _teamsPath(workspaceId),
            orderByField: null,
          ),
        )
        .first;

    var upserted = 0;
    for (final teamDoc in teamsSnap.docs) {
      final teamId = teamDoc.id;
      final legacyMembers = await _firestoreService
          .readAll(
            FirestoreParams(
              collectionPath: '${_teamsPath(workspaceId)}/$teamId/Members',
              orderByField: null,
            ),
          )
          .first;

      for (final memberDoc in legacyMembers.docs) {
        final legacy = MemberModel.fromFirestore(
          data: memberDoc.data(),
          uid: memberDoc.id,
          workspaceId: workspaceId,
        );
        await upsertWorkspaceMember(
          member: legacy,
          teamId: teamId,
          teamRole: legacy.role,
        );
        await addMemberIdToTeam(
          workspaceId: workspaceId,
          teamId: teamId,
          memberGithubId: legacy.uid,
          isTeamLead: legacy.role.toLowerCase().contains('lead'),
        );
        upserted++;
      }

      // Also index any ids present on the team doc without a legacy Members doc.
      final data = teamDoc.data();
      final ids = (data['member ids'] as List?) ?? const [];
      for (final raw in ids) {
        final id = raw.toString();
        if (id.isEmpty) continue;
        final existing = await findMemberByUid(
          workspaceId: workspaceId,
          uid: id,
        );
        if (existing != null) {
          if (!existing.teamIds.contains(teamId)) {
            var teamRole = existing.roleForTeam(teamId);
            final lead = RepoRoles.teamLead.label;
            // Don't carry a Team Lead role over from another team.
            if (existing.teamRoles.isNotEmpty &&
                !existing.teamRoles.containsKey(teamId) &&
                teamRole.toLowerCase() == lead.toLowerCase()) {
              final leads = (data['team lead ids'] as List?) ?? const [];
              teamRole = leads.map((e) => e.toString()).contains(id)
                  ? lead
                  : RepoRoles.developer.label;
            }
            await upsertWorkspaceMember(
              member: existing,
              teamId: teamId,
              teamRole: teamRole,
            );
            upserted++;
          }
          continue;
        }
        await upsertWorkspaceMember(
          member: MemberModel(
            uid: id,
            memberName: id,
            memberEmail: '',
            memberAvatarUrl: '',
            role: '',
            joinedAt: DateTime.now(),
            githubUsername: id,
            workspaceId: workspaceId,
            invitedBy: null,
          ),
          teamId: teamId,
        );
        upserted++;
      }
    }
    try {
      await syncWorkspaceTeamLeadIds(workspaceId: workspaceId);
    } catch (_) {
      // Members can open a workspace, but only admins may rewrite teamLeadIds.
    }
    return upserted;
  }
}
