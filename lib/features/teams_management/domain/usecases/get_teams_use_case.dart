import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/domain/repository/teams_repository_interface.dart';
import 'package:dev_hub/features/teams_management/params/team_params.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/usecases/usecase.dart';

class GetTeamsUseCase implements UseCase<Stream<List<TeamEntity>>, TeamParams> {
  final TeamsRepositoryInterface _repository;

  GetTeamsUseCase(this._repository);

  @override
  Future<Either<Failure, Stream<List<TeamEntity>>>> call(
    TeamParams teamParams,
  ) async {
    final stream = await _repository.getTeams(
      workspaceId: teamParams.workspaceId!,
      memberGithubId: teamParams.memberId!,
      memberUsername: teamParams.memberUsername,
    );
    return stream;
  }
}
