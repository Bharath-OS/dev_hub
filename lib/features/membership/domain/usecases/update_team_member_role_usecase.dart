import 'package:dev_hub/core/constants/repo_roles.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/membership/domain/repository/membership_repository.dart';
import 'package:fpdart/fpdart.dart';

class UpdateTeamMemberRoleParams {
  final String orgName;
  final String teamSlug;
  final String workspaceId;
  final String teamId;
  final String memberUid;
  final String username;
  final RepoRoles role;
  final String? owner;
  final String? repo;

  const UpdateTeamMemberRoleParams({
    required this.orgName,
    required this.teamSlug,
    required this.workspaceId,
    required this.teamId,
    required this.memberUid,
    required this.username,
    required this.role,
    this.owner,
    this.repo,
  });
}

class UpdateTeamMemberRoleUseCase
    implements UseCase<void, UpdateTeamMemberRoleParams> {
  final MembershipRepository _repository;

  UpdateTeamMemberRoleUseCase(this._repository);

  @override
  Future<Either<Failure, void>> call(UpdateTeamMemberRoleParams params) {
    return _repository.updateTeamMemberRole(
      orgName: params.orgName,
      teamSlug: params.teamSlug,
      workspaceId: params.workspaceId,
      teamId: params.teamId,
      memberUid: params.memberUid,
      username: params.username,
      role: params.role,
      owner: params.owner,
      repo: params.repo,
    );
  }
}
