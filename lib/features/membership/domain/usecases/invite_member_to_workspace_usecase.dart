import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/membership/domain/entity/invite_member_result.dart';
import 'package:dev_hub/features/membership/domain/repository/membership_repository.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/usecases/usecase.dart';

class InviteMemberToWorkspaceUseCase
    implements UseCase<MemberAddedSuccess, InvitationParams> {
  final MembershipRepository _repository;
  InviteMemberToWorkspaceUseCase(this._repository);

  @override
  Future<Either<Failure, MemberAddedSuccess>> call(
    InvitationParams params,
  ) {
    // Team-scoped invites (Team Info → Add) join the GitHub team so members
    // inherit the team's base repo permission. Workspace-scoped invites still
    // grant direct repository collaborator access.
    if (params.isTeamInvite) {
      return _repository.addTeamMember(params);
    }
    return _repository.addRepositoryCollaborator(params);
  }
}
