import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/notifications/data/notification_deep_link_resolver.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ensures Firebase Core is stubbed before any Firestore access in tests.
void ensureFirebaseCoreMocks() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
}

/// Subclass that never reads Firestore (overrides all loaders).
class FakeNotificationDeepLinkResolver extends NotificationDeepLinkResolver {
  FakeNotificationDeepLinkResolver({
    this.stubWorkspace,
    this.stubTeam,
    this.stubTask,
    this.stubCall,
  }) : super(firestore: FirebaseFirestore.instance);

  final WorkspaceEntity? stubWorkspace;
  final TeamEntity? stubTeam;
  final TasksEntity? stubTask;
  final TeamCallEntity? stubCall;

  @override
  Future<WorkspaceEntity?> loadWorkspace(String workspaceId) async =>
      stubWorkspace;

  @override
  Future<TeamEntity?> loadTeam({
    required String workspaceId,
    required String teamId,
  }) async =>
      stubTeam;

  @override
  Future<TasksEntity?> loadTask({
    required String workspaceId,
    required String teamId,
    required String taskId,
  }) async =>
      stubTask;

  @override
  Future<TeamCallEntity?> loadCall({
    required String workspaceId,
    required String teamId,
    required String callId,
  }) async =>
      stubCall;
}