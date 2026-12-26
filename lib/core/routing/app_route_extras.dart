import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';

final class ChooseOrgRouteExtra {
  final UserEntity user;

  const ChooseOrgRouteExtra(this.user);
}

final class NoOrganizationRouteExtra {
  final UserEntity user;

  const NoOrganizationRouteExtra(this.user);
}

final class MemberOnlyRouteExtra {
  final UserEntity user;
  final GitHubOrgInfo? selectedOrg;

  const MemberOnlyRouteExtra({
    required this.user,
    this.selectedOrg,
  });
}

final class TeamChatRouteExtra {
  final TeamEntity? team;
  final WorkspaceEntity? workspace;

  const TeamChatRouteExtra({this.team, this.workspace});
}

final class TeamScopedRouteExtra {
  final TeamEntity team;
  final WorkspaceEntity? workspace;
  final bool initialBoardView;

  const TeamScopedRouteExtra({
    required this.team,
    this.workspace,
    this.initialBoardView = false,
  });
}

final class TaskDetailRouteExtra {
  final TeamEntity team;
  final TasksEntity task;
  final String githubUsername;

  const TaskDetailRouteExtra({
    required this.team,
    required this.task,
    required this.githubUsername,
  });
}

final class WorkspaceScopedRouteExtra {
  final WorkspaceEntity workspace;

  const WorkspaceScopedRouteExtra(this.workspace);
}

final class CallRouteExtra {
  final TeamCallEntity call;
  final String localFirebaseUid;

  const CallRouteExtra({
    required this.call,
    required this.localFirebaseUid,
  });
}

final class ImageViewerRouteExtra {
  final String imageUrl;

  const ImageViewerRouteExtra(this.imageUrl);
}