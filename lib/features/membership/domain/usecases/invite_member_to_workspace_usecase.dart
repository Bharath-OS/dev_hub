import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/membership/domain/entity/invite_member_result.dart';
import 'package:dev_hub/features/membership/domain/repository/membership_repository.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/usecases/usecase.dart';

class InviteMemberToWorkspaceUseCase
    implements UseCase<InviteMemberResult, InvitationParams> {
  final MembershipRepository _repository;
  InviteMemberToWorkspaceUseCase(this._repository);

  @override
  Future<Either<Failure, InviteMemberResult>> call(
    InvitationParams params,
  ) async {
    final accessResult = await _repository.addRepositoryCollaborator(params);
    return accessResult.fold((failure) => left(failure), (member) {
      return right(MemberAddedSuccess(member));
    });
  }
}
