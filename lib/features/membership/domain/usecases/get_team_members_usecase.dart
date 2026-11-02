import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/domain/repository/membership_repository.dart';
import 'package:fpdart/fpdart.dart';

class GetTeamMembersParams {
  final String workspaceId;
  final String teamId;

  const GetTeamMembersParams({
    required this.workspaceId,
    required this.teamId,
  });
}

class GetTeamMembersUseCase
    implements UseCase<Stream<List<MemberEntity>>, GetTeamMembersParams> {
  final MembershipRepository _repository;

  GetTeamMembersUseCase(this._repository);

  @override
  Future<Either<Failure, Stream<List<MemberEntity>>>> call(
    GetTeamMembersParams params,
  ) {
    return _repository.getTeamMembers(
      workspaceId: params.workspaceId,
      teamId: params.teamId,
    );
  }
}
