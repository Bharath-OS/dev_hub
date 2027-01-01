import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/milestone/data/models/milestone_model.dart';
import 'package:dev_hub/features/milestone/domain/entity/milestone_entity.dart';
import 'package:dev_hub/features/notifications/domain/notification_deep_link_resolver.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/teams_management/data/model/team_model.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/data/model/workspace_model.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';

/// Firestore-backed [NotificationDeepLinkResolver] for production.
class FirestoreNotificationDeepLinkResolver
    implements NotificationDeepLinkResolver {
  final FirebaseFirestore _firestore;

  FirestoreNotificationDeepLinkResolver({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<WorkspaceEntity?> loadWorkspace(String workspaceId) async {
    final snap =
        await _firestore.collection('Workspaces').doc(workspaceId).get();
    if (!snap.exists || snap.data() == null) return null;
    return WorkspaceModel.fromFirestore(snap.data()!);
  }

  @override
  Future<TeamEntity?> loadTeam({
    required String workspaceId,
    required String teamId,
  }) async {
    final snap = await _firestore
        .collection('Workspaces')
        .doc(workspaceId)
        .collection('Teams')
        .doc(teamId)
        .get();
    if (!snap.exists || snap.data() == null) return null;
    final data = Map<String, dynamic>.from(snap.data()!);
    final parsedId = int.tryParse(teamId);
    if (parsedId != null) {
      data['id'] = parsedId;
    } else if (data['id'] == null) {
      data['id'] = teamId;
    }
    return TeamModel.fromMap(data);
  }

  @override
  Future<TeamCallEntity?> loadCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  }) async {
    final snap = await _firestore
        .collection('Workspaces')
        .doc(workspaceId)
        .collection('Teams')
        .doc(teamId)
        .collection('Calls')
        .doc(callId)
        .get();
    if (!snap.exists || snap.data() == null) return null;
    return TeamCallModel.fromFirestore(snap.id, snap.data()!).toEntity();
  }

  @override
  Future<TasksEntity?> loadTask({
    required String workspaceId,
    required String teamId,
    required String taskId,
  }) async {
    final snap = await _firestore
        .collection('Workspaces')
        .doc(workspaceId)
        .collection('Teams')
        .doc(teamId)
        .collection('Tasks')
        .doc(taskId)
        .get();
    if (!snap.exists || snap.data() == null) return null;
    return IssueModel.fromFirestore(snap.data()!).toEntity();
  }

  @override
  Future<MilestoneEntity?> loadMilestone({
    required String workspaceId,
    required String milestoneId,
  }) async {
    final snap = await _firestore
        .collection('Workspaces')
        .doc(workspaceId)
        .collection('Milestones')
        .doc(milestoneId)
        .get();
    if (!snap.exists || snap.data() == null) return null;
    return MilestoneModel.fromFirestore(snap.data()!, documentId: milestoneId);
  }
}
