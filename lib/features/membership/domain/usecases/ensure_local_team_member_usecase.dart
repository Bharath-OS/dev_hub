import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/membership/domain/repository/membership_repository.dart';
import 'package:fpdart/fpdart.dart';

class EnsureLocalTeamMemberParams {
  final String workspaceId;
  final String teamId;
  final String memberUid;
  final String username;
  final String displayName;
  final String avatarUrl;
  final String email;
  final String role;
  final bool isTeamLead;

  const EnsureLocalTeamMemberParams({
    required this.workspaceId,
    required this.teamId,
    required this.memberUid,
    required this.username,
    required this.displayName,
    required this.avatarUrl,
    required this.email,
    required this.role,
    required this.isTeamLead,
  });
}

class EnsureLocalTeamMemberUseCase
    implements UseCase<void, EnsureLocalTeamMemberParams> {
  final MembershipRepository _repository;

  EnsureLocalTeamMemberUseCase(this._repository);

  @override
  Future<Either<Failure, void>> call(EnsureLocalTeamMemberParams params) {
    return _repository.ensureLocalTeamMember(
      workspaceId: params.workspaceId,
      teamId: params.teamId,
      memberUid: params.memberUid,
      username: params.username,
      displayName: params.displayName,
      avatarUrl: params.avatarUrl,
      email: params.email,
      role: params.role,
      isTeamLead: params.isTeamLead,
    );
  }
}
