import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/profile/domain/repository/user_profile_repository.dart';
import 'package:fpdart/fpdart.dart';

class RemoveOrgMemberUseCase implements UseCase<void, RemoveOrgMemberParams> {
  final UserProfileRepository _repository;

  const RemoveOrgMemberUseCase(this._repository);

  @override
  Future<Either<Failure, void>> call(RemoveOrgMemberParams params) {
    return _repository.removeOrgMember(
      orgName: params.orgName,
      username: params.username,
      pendingInvitation: params.pendingInvitation,
    );
  }
}

class RemoveOrgMemberParams {
  final String orgName;
  final String username;
  final bool pendingInvitation;

  const RemoveOrgMemberParams({
    required this.orgName,
    required this.username,
    this.pendingInvitation = false,
  });
}
