import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/domain/repository/membership_repository.dart';
import 'package:fpdart/fpdart.dart';

class GetWorkspaceMembersUseCase
    implements UseCase<Stream<List<MemberEntity>>, String> {
  final MembershipRepository _repository;

  GetWorkspaceMembersUseCase(this._repository);

  @override
  Future<Either<Failure, Stream<List<MemberEntity>>>> call(
    String workspaceId,
  ) {
    return _repository.getWorkspaceMembers(workspaceId);
  }
}