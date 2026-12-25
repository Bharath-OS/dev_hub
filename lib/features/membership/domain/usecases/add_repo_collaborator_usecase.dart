import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/membership/domain/entity/invite_member_result.dart';
import 'package:dev_hub/features/membership/domain/repository/membership_repository.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:fpdart/fpdart.dart';

/// Grants GitHub repository access. Separate from adding the person in Firestore.
class AddRepoCollaboratorUseCase
    implements UseCase<MemberAddedSuccess, InvitationParams> {
  final MembershipRepository _repository;

  AddRepoCollaboratorUseCase(this._repository);

  @override
  Future<Either<Failure, MemberAddedSuccess>> call(InvitationParams params) {
    final username = params.userName?.trim() ?? '';
    final owner = params.ownerName?.trim() ?? '';
    final repo = params.repoName?.trim() ?? '';
    final workspaceId = params.workspaceId?.trim() ?? '';
    if (username.isEmpty ||
        owner.isEmpty ||
        repo.isEmpty ||
        workspaceId.isEmpty ||
        params.repoRole == null) {
      return Future.value(
        left(
          Failure(
            'Username, repository, workspace, and role are required to grant repository access.',
          ),
        ),
      );
    }
    return _repository.addRepositoryCollaborator(params);
  }
}
