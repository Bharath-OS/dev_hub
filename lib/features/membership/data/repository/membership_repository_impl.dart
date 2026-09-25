import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_firestore_datasource.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_github_datasource_impl.dart';
import 'package:dev_hub/features/membership/domain/entity/invitation_entity.dart';
import 'package:dev_hub/features/membership/domain/entity/invited_user_entity.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/domain/repository/membership_repository.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:fpdart/fpdart.dart';

class MembershipRepositoryImpl implements MembershipRepository {
  final MembershipGithubDatasource _gitHubApiService;
  final MembershipFirestoreDatasource _remoteDatabaseService;

  MembershipRepositoryImpl({
    required this._gitHubApiService,
    required this._remoteDatabaseService,
  });
  @override
  Future<Either<Failure, List<InvitedUserEntity>>> searchUser(
    String searchQuery,
  ) async {
    try {
      final response = await _gitHubApiService.searchUserFromGitHub(
        searchQuery,
      );
      return right(response);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> inviteUser(String userId, String workspaceId) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, MemberEntity>> addRepositoryCollaborator(
    InvitationParams params,
  ) async {
    try {
      final memberModel = await _gitHubApiService.giveRepoAccess(
        username: params.userName!,
        role: params.repoRole!.apiValue,
        ownerName: params.ownerName!,
        repoName: params.repoName!,
        workspaceId: params.workspaceId!,
        invitedBy: params.invitedBy ?? '',
      );
      if (memberModel == null) {
        return left(
          Failure('Failed to grant repository access to ${params.userName!}.'),
        );
      }
      final member = await _remoteDatabaseService.addMember(
        InvitationParams.toMemberModel(memberModel),
      );
      return right(member);
    } on Failure catch (failure) {
      return left(failure);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> checkMembership({
    required String orgName,
    required String userName,
  }) async {
    try {
      final isMember = await _gitHubApiService.checkOrgMembershipStatus(
        orgName: orgName,
        userName: userName,
      );
      return right(isMember);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, InvitationEntity>> sendOrgInvitation(
    InvitationParams params,
  ) async {
    try {
      final githubInvitationResult = await _gitHubApiService.sendOrgInvitation(
        orgName: params.orgName!,
        inviteeId: params.inviteeId!,
        role: params.orgRole,
        workspaceId: params.workspaceId!,
        invitedBy: params.invitedBy ?? '',
      );
      if (githubInvitationResult == null) {
        return left(Failure('Couldn\'t send invitation'));
      }
      final response = await _remoteDatabaseService.createInvitation(
        InvitationParams.toInvitationModel(githubInvitationResult),
      );
      return right(response);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> checkCollaborator({required String orgName, required String repoName, required String userName}) async {
    try{
      final isCollaborator = await _gitHubApiService.checkRepoAccess(
        orgName: orgName,
        repoName: repoName,
        username: userName,
      );
      return right(isCollaborator);
    }catch(error){
      return left(Failure(error.toString()));
    }
  }
}
