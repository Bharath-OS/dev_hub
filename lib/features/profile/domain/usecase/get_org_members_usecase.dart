import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/profile/domain/entitiy/org_member_preview_entity.dart';
import 'package:dev_hub/features/profile/domain/repository/user_profile_repository.dart';
import 'package:fpdart/fpdart.dart';

class GetOrgMembersUseCase
    implements UseCase<List<OrgMemberPreviewEntity>, OrgMembersParams> {
  final UserProfileRepository _repository;

  const GetOrgMembersUseCase(this._repository);

  @override
  Future<Either<Failure, List<OrgMemberPreviewEntity>>> call(
    OrgMembersParams params,
  ) {
    return _repository.getOrgMembers(orgName: params.orgName);
  }
}

class OrgMembersParams {
  final String orgName;

  const OrgMembersParams({required this.orgName});
}
