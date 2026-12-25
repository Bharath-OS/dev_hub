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
  Future<Either<Failure, MemberAddedSuccess>> call(InvitationParams params) {
    if (params.teamId != null && params.teamId!.trim().isNotEmpty) {
      return _repository.addTeamMember(params);
    }
    return _repository.addWorkspaceMember(params);
  }
}
