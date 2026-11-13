import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:fpdart/fpdart.dart';

import '../repository/user_profile_repository.dart';

class InviteMemberToOrganizationUseCase
    implements UseCase<void, InvitationParams> {
  final UserProfileRepository _repository;
  InviteMemberToOrganizationUseCase(this._repository);

  @override
  Future<Either<Failure, void>> call(InvitationParams params) async {
    final checkMemberResult = await _repository.checkMembership(
      orgName: params.orgName!,
      userName: params.userName!,
    );
    return checkMemberResult.fold((onError) => left(onError), (isMember) async {
      final result = await _repository.sendOrgInvitation(params);
      return result.fold((error) => left(error), (_) => right(null));
    });
  }
}