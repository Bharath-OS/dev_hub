import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/data/models/user_model.dart';
import 'package:dev_hub/features/membership/domain/entity/invitation_entity.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:dev_hub/features/profile/data/datasource/github_organization_datasource.dart';
import 'package:dev_hub/features/profile/data/datasource/profile_org_invitation_datasource.dart';
import 'package:dev_hub/features/profile/data/datasource/profile_remote_datasource.dart';
import 'package:dev_hub/features/profile/domain/params/user_params.dart';
import 'package:fpdart/fpdart.dart';

import '../../../auth/data/datasource/remote/auth_remote_database_interface.dart';
import '../../domain/repository/user_profile_repository.dart';

class UserProfileRepositoryImpl implements UserProfileRepository {
  final ProfileRemoteDataSource _remoteDataSource;
  final AuthRemoteDatabaseInterface _remoteDatabase;
  final GithubOrganizationDatasource _githubOrganizationDataSource;
  final ProfileOrgInvitationDatasource _profileOrgInvitationDataSource;

  UserProfileRepositoryImpl({
    required ProfileRemoteDataSource remoteDataSource,
    required AuthRemoteDatabaseInterface remoteDatabase,
    required GithubOrganizationDatasource githubOrganizationDataSource,
    required ProfileOrgInvitationDatasource profileOrgInvitationDataSource,
  })  : _remoteDataSource = remoteDataSource,
        _remoteDatabase = remoteDatabase,
        _githubOrganizationDataSource = githubOrganizationDataSource,
        _profileOrgInvitationDataSource = profileOrgInvitationDataSource;

  @override
  Future<Either<Failure, UserModel>> editUserDetails(UserParams params) async {
    try {
      if (params.userName == null) {
        return Left(Failure('Username is required'));
      }

      final userModel = await _remoteDataSource.updateDisplayName(
        newDisplayName: params.userName!,
      );

      await _remoteDatabase.updateUser(
        userId: userModel.id,
        fields: {'displayName': params.userName},
      );

      return Right(userModel);
    } catch (e) {
      return Left(Failure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> checkMembership({
    required String orgName,
    required String userName,
  }) async {
    try {
      final isMember = await _githubOrganizationDataSource
          .checkOrgMembershipStatus(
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
      final githubInvitationResult = await _githubOrganizationDataSource
          .sendOrgInvitation(
            orgName: params.orgName!,
            inviteeId: params.inviteeId!,
            role: params.orgRole,
            workspaceId: params.workspaceId!,
            invitedBy: params.invitedBy ?? '',
          );
      if (githubInvitationResult == null) {
        return left(Failure('Couldn\'t send invitation'));
      }
      final response = await _profileOrgInvitationDataSource.createInvitation(
        InvitationParams.toInvitationModel(githubInvitationResult),
      );
      return right(response);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }
}
