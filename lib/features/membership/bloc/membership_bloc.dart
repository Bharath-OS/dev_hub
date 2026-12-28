import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/membership/domain/entity/invited_user_entity.dart';
import 'package:dev_hub/features/membership/domain/usecases/add_repo_collaborator_usecase.dart';
import 'package:dev_hub/features/membership/domain/usecases/ensure_local_team_member_usecase.dart';
import 'package:dev_hub/features/membership/domain/usecases/invite_member_to_workspace_usecase.dart';
import 'package:dev_hub/features/membership/domain/usecases/remove_team_member_usecase.dart';
import 'package:dev_hub/features/membership/domain/usecases/update_team_member_role_usecase.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/entity/invtee_invite_result.dart';

part 'membership_event.dart';
part 'membership_state.dart';

class MembershipBloc extends Bloc<MembershipEvent, MembershipState> {
  final InviteMemberToWorkspaceUseCase inviteMemberToWorkspaceUseCase;
  final AddRepoCollaboratorUseCase addRepoCollaboratorUseCase;
  final RemoveTeamMemberUseCase removeTeamMemberUseCase;
  final UpdateTeamMemberRoleUseCase updateTeamMemberRoleUseCase;
  final EnsureLocalTeamMemberUseCase ensureLocalTeamMemberUseCase;

  MembershipBloc({
    required this.inviteMemberToWorkspaceUseCase,
    required this.addRepoCollaboratorUseCase,
    required this.removeTeamMemberUseCase,
    required this.updateTeamMemberRoleUseCase,
    required this.ensureLocalTeamMemberUseCase,
  }) : super(MembershipInitial()) {
    on<InviteMembersEvent>(_onInviteMembers);
    on<RemoveTeamMemberEvent>(_onRemoveTeamMember);
    on<UpdateTeamMemberRoleEvent>(_onUpdateTeamMemberRole);
    on<EnsureSelfOnTeamEvent>(_onEnsureSelfOnTeam);
  }

  Future<void> _onInviteMembers(
    InviteMembersEvent event,
    Emitter<MembershipState> emit,
  ) async {
    emit(InvitingMembersState());
    final results = <InviteeInviteResult>[];
    final team = event.team;

    for (final user in event.invitees) {
      final result = await inviteMemberToWorkspaceUseCase.call(
        InvitationParams(
          inviteeId: user.inviteeId,
          repoRole: user.role,
          workspaceId: event.workspace.id,
          repoName: event.workspace.repositoryName,
          orgName: event.workspace.githubOrgLogin,
          ownerName: event.workspace.githubOrgLogin,
          userName: user.username,
          invitedBy: event.workspace.adminId,
          memberName: user.fullName,
          memberAvatarUrl: user.avatarUrl,
          teamSlug: team?.githubTeamSlug,
          teamId: team?.id.toString(),
        ),
      );
      await result.fold(
        (failure) async {
          results.add(
            InviteeInviteResult(
              username: user.username,
              success: false,
              message: failure.message,
            ),
          );
        },
        (invitation) async {
          var message = invitation.message;
          var success = true;
          if (event.grantRepoAccess) {
            final grant = await addRepoCollaboratorUseCase.call(
              InvitationParams(
                inviteeId: user.inviteeId,
                repoRole: user.role,
                workspaceId: event.workspace.id,
                repoName: team?.resolvedRepo.isNotEmpty == true
                    ? team!.resolvedRepo
                    : event.workspace.repositoryName,
                orgName: event.workspace.githubOrgLogin,
                ownerName: team?.resolvedOwner.isNotEmpty == true
                    ? team!.resolvedOwner
                    : event.workspace.githubOrgLogin,
                userName: user.username,
                invitedBy: event.workspace.adminId,
                memberName: user.fullName,
                memberAvatarUrl: user.avatarUrl,
                teamId: team?.id.toString(),
              ),
            );
            grant.fold(
              (failure) {
                success = false;
                message =
                    '${invitation.message} Repository access was not granted: ${failure.message}';
              },
              (granted) {
                message = '${invitation.message} ${granted.message}';
              },
            );
          }
          results.add(
            InviteeInviteResult(
              username: user.username,
              success: success,
              message: message,
            ),
          );
        },
      );
    }

    final successCount = results.where((r) => r.success).length;
    final failureCount = results.length - successCount;

    if (successCount == 0) {
      final errorMessages = results
          .map((r) => '${r.username}: ${r.message}')
          .join('\n');
      emit(InviteFailureState(errorMessages));
    } else {
      emit(
        InviteMemberSuccess(
          results: results,
          successCount: successCount,
          failureCount: failureCount,
        ),
      );
    }
  }

  Future<void> _onRemoveTeamMember(
    RemoveTeamMemberEvent event,
    Emitter<MembershipState> emit,
  ) async {
    emit(TeamMemberActionInProgress());
    final result = await removeTeamMemberUseCase.call(
      RemoveTeamMemberParams(
        orgName: event.orgName,
        teamSlug: event.teamSlug,
        workspaceId: event.workspaceId,
        teamId: event.teamId,
        memberUid: event.memberUid,
        username: event.username,
      ),
    );
    result.fold(
      (failure) => emit(TeamMemberActionFailure(failureMessage(failure))),
      (_) => emit(
        TeamMemberActionSuccess('@${event.username} removed from the team.'),
      ),
    );
  }

  Future<void> _onUpdateTeamMemberRole(
    UpdateTeamMemberRoleEvent event,
    Emitter<MembershipState> emit,
  ) async {
    emit(TeamMemberActionInProgress());
    final result = await updateTeamMemberRoleUseCase.call(
      UpdateTeamMemberRoleParams(
        orgName: event.orgName,
        teamSlug: event.teamSlug,
        workspaceId: event.workspaceId,
        teamId: event.teamId,
        memberUid: event.memberUid,
        username: event.username,
        role: event.role,
        owner: event.owner,
        repo: event.repo,
      ),
    );
    result.fold(
      (failure) => emit(TeamMemberActionFailure(failureMessage(failure))),
      (_) => emit(
        TeamMemberActionSuccess(
          '@${event.username} is now ${event.role.label}.',
        ),
      ),
    );
  }

  /// Silent backfill — does not emit loading/success to avoid UI noise.
  Future<void> _onEnsureSelfOnTeam(
    EnsureSelfOnTeamEvent event,
    Emitter<MembershipState> emit,
  ) async {
    await ensureLocalTeamMemberUseCase.call(
      EnsureLocalTeamMemberParams(
        workspaceId: event.workspaceId,
        teamId: event.teamId,
        memberUid: event.memberUid,
        username: event.username,
        displayName: event.displayName,
        avatarUrl: event.avatarUrl,
        email: event.email,
        role: event.role,
        isTeamLead: event.isTeamLead,
      ),
    );
  }
}
