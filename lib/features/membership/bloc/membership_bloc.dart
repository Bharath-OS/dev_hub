import 'package:dev_hub/features/membership/domain/usecases/invite_member_to_workspace_usecase.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dev_hub/features/membership/domain/entity/invited_user_entity.dart';
import 'package:equatable/equatable.dart';
import '../domain/entity/invtee_invite_result.dart';

part 'membership_event.dart';
part 'membership_state.dart';

class MembershipBloc extends Bloc<MembershipEvent, MembershipState> {
  final InviteMemberToWorkspaceUseCase _inviteMemberToWorkspaceUseCase;

  MembershipBloc({required this._inviteMemberToWorkspaceUseCase})
    : super(MembershipInitial()) {
    on<InviteMembersEvent>((event, emit) async {
      emit(InvitingMembersState());
      //for storing the invitation results for handling multiple invitations as a batch.
      final results = <InviteeInviteResult>[];
      final team = event.team;

      for (final user in event.invitees) {
        final result = await _inviteMemberToWorkspaceUseCase.call(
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
        result.fold(
          (failure) {
            results.add(
              InviteeInviteResult(
                username: user.username,
                success: false,
                message: failure.message,
              ),
            );
          },
          (invitation) {
            results.add(
              InviteeInviteResult(
                username: user.username,
                success: true,
                message: invitation.message,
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
    });
  }
}
