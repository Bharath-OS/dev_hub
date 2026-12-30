import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';

/// Workspace / team RBAC helpers. ACL arrays store GitHub ids as strings
/// (`adminUids`, `member ids`, `team lead ids`); username is legacy fallback.
///
/// Not meant to be constructed — only static helpers (namespace-style).
final class AccessControl {
  AccessControl._();

  /// GitHub organization role stored on [UserEntity.currentRole]
  /// (`admin` / `owner` / `member`).
  static bool isOrgAdmin(String? currentRole) {
    final role = currentRole?.trim().toLowerCase() ?? '';
    return role == 'admin' || role == 'owner';
  }

  static bool isOrgMember(String? currentRole) {
    final role = currentRole?.trim().toLowerCase() ?? '';
    return role == 'member' || role == 'direct_member';
  }

  static bool isWorkspaceAdmin({
    required WorkspaceEntity workspace,
    required String githubId,
  }) {
    final id = githubId.trim();
    if (id.isEmpty) return false;
    if (workspace.adminId == id) return true;
    return workspace.adminUids.contains(id);
  }

  static bool isTeamLead({
    required TeamEntity team,
    required String githubId,
    String? githubUsername,
  }) {
    final id = githubId.trim();
    final leads = team.teamLeadIds.map((e) => e.toString()).toList();
    if (id.isNotEmpty && leads.contains(id)) return true;

    final username = githubUsername?.trim() ?? '';
    if (username.isEmpty) return false;
    return leads.any((e) => e.toLowerCase() == username.toLowerCase());
  }

  /// True when [members] includes this user with Team Lead or Workspace Admin.
  ///
  /// With [teamId], a Team Lead role counts only for that team. The legacy
  /// [MemberEntity.role] mirrors the most recently assigned team role, so it
  /// is used only when the member has no per-team roles. Members loaded for
  /// another workspace are ignored when [workspaceId] is set.
  static bool hasElevatedMemberRole({
    required List<MemberEntity> members,
    required String githubId,
    String? githubUsername,
    String? teamId,
    String? workspaceId,
  }) {
    final scoped = (workspaceId == null || workspaceId.isEmpty)
        ? members
        : members
              .where(
                (m) => m.workspaceId.isEmpty || m.workspaceId == workspaceId,
              )
              .toList();
    final me = _findSelf(
      members: scoped,
      githubId: githubId,
      githubUsername: githubUsername,
    );
    if (me == null) return false;

    final legacyRole = me.role.trim().toLowerCase();
    if (teamId == null || teamId.isEmpty) {
      return _isAdminRole(legacyRole) || _isLeadRole(legacyRole);
    }

    final teamRole = (me.teamRoles[teamId] ?? '').trim().toLowerCase();
    if (teamRole.isNotEmpty) {
      return _isAdminRole(teamRole) || _isLeadRole(teamRole);
    }
    if (_isAdminRole(legacyRole)) return true;
    if (!_isLeadRole(legacyRole) || me.teamRoles.isNotEmpty) return false;
    return me.teamIds.isEmpty || me.teamIds.contains(teamId);
  }

  static bool _isLeadRole(String role) =>
      role == RepoRoles.teamLead.label.toLowerCase();

  static bool _isAdminRole(String role) =>
      role == RepoRoles.workspaceAdmin.label.toLowerCase() ||
      role == 'admin' ||
      role == 'owner';

  /// Create / edit / delete workspace milestones.
  ///
  /// Only workspace admins (`adminUids` / primary `adminId`) may manage.
  /// Team leads and developers may view milestones only.
  static bool canManageMilestones({
    required WorkspaceEntity workspace,
    required String githubId,
    String? githubUsername,
    List<MemberEntity> members = const [],
  }) {
    return isWorkspaceAdmin(workspace: workspace, githubId: githubId);
  }

  /// True when the user's GitHub username is on the task assignees list.
  static bool canUpdateTask({
    required TasksEntity task,
    required String githubUsername,
  }) {
    final username = githubUsername.trim().toLowerCase();
    if (username.isEmpty) return false;
    return task.assignees.any((member) {
      final login = member.githubUsername.trim().toLowerCase();
      if (login.isNotEmpty) return login == username;
      final uid = member.uid.trim().toLowerCase();
      final name = member.memberName.trim().toLowerCase();
      return (uid.isNotEmpty ? uid : name) == username;
    });
  }

  /// Assignee, team lead, or workspace admin may change workflow status.
  static bool canTransitionTaskStatus({
    required TasksEntity task,
    required TeamEntity team,
    required String githubId,
    required String githubUsername,
    WorkspaceEntity? workspace,
    List<MemberEntity> members = const [],
  }) {
    return canEditOrCompleteTask(
      task: task,
      team: team,
      githubId: githubId,
      githubUsername: githubUsername,
      workspace: workspace,
      members: members,
    );
  }

  /// Assignee, team lead, or workspace admin may edit / mark complete.
  static bool canEditOrCompleteTask({
    required TasksEntity task,
    required TeamEntity team,
    required String githubId,
    required String githubUsername,
    WorkspaceEntity? workspace,
    List<MemberEntity> members = const [],
  }) {
    if (canUpdateTask(task: task, githubUsername: githubUsername)) {
      return true;
    }
    return canDeleteTask(
      team: team,
      githubId: githubId,
      githubUsername: githubUsername,
      workspace: workspace,
      members: members,
    );
  }

  /// Team lead or workspace admin may delete a task.
  static bool canDeleteTask({
    required TeamEntity team,
    required String githubId,
    String? githubUsername,
    WorkspaceEntity? workspace,
    List<MemberEntity> members = const [],
  }) {
    if (workspace != null &&
        isWorkspaceAdmin(workspace: workspace, githubId: githubId)) {
      return true;
    }
    if (isTeamLead(
      team: team,
      githubId: githubId,
      githubUsername: githubUsername,
    )) {
      return true;
    }
    return hasElevatedMemberRole(
      members: members,
      githubId: githubId,
      githubUsername: githubUsername,
      teamId: team.id.toString(),
      workspaceId: team.workspaceId,
    );
  }

  /// Create tasks and invite / manage team members.
  ///
  /// [workspace] is optional: invited users may not have the workspace in their
  /// local [WorkspaceBloc] list. Without it we still honor team-lead / member
  /// role checks from the team doc and Members stream.
  static bool canManageTeam({
    WorkspaceEntity? workspace,
    required TeamEntity team,
    required String githubId,
    String? githubUsername,
    List<MemberEntity> members = const [],
  }) {
    if (workspace != null &&
        isWorkspaceAdmin(workspace: workspace, githubId: githubId)) {
      return true;
    }
    if (isTeamLead(
      team: team,
      githubId: githubId,
      githubUsername: githubUsername,
    )) {
      return true;
    }
    return hasElevatedMemberRole(
      members: members,
      githubId: githubId,
      githubUsername: githubUsername,
      teamId: team.id.toString(),
      workspaceId: team.workspaceId,
    );
  }

  static MemberEntity? _findSelf({
    required List<MemberEntity> members,
    required String githubId,
    String? githubUsername,
  }) {
    final id = githubId.trim();
    final username = githubUsername?.trim().toLowerCase() ?? '';
    if (id.isNotEmpty) {
      for (final member in members) {
        if (member.uid == id) return member;
      }
    }
    if (username.isNotEmpty) {
      for (final member in members) {
        if (member.githubUsername.trim().toLowerCase() == username) {
          return member;
        }
      }
    }
    return null;
  }
}
