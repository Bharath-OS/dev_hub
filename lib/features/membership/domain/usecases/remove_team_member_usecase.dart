import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/membership/domain/repository/membership_repository.dart';
import 'package:fpdart/fpdart.dart';

class RemoveTeamMemberParams {
  final String orgName;
  final String teamSlug;
  final String workspaceId;
  final String teamId;
  final String memberUid;
  final String username;

  const RemoveTeamMemberParams({
    required this.orgName,
    required this.teamSlug,
    required this.workspaceId,
    required this.teamId,
    required this.memberUid,
    required this.username,
  });
}

class RemoveTeamMemberUseCase implements UseCase<void, RemoveTeamMemberParams> {
  final MembershipRepository _repository;

  RemoveTeamMemberUseCase(this._repository);

  @override
  Future<Either<Failure, void>> call(RemoveTeamMemberParams params) {
    return _repository.removeTeamMember(
      orgName: params.orgName,
      teamSlug: params.teamSlug,
      workspaceId: params.workspaceId,
      teamId: params.teamId,
      memberUid: params.memberUid,
      username: params.username,
    );
  }
}
