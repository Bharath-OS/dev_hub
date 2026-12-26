// ignore_for_file: prefer_initializing_formals

import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/membership/data/data%20source/remote/membership_firestore_datasource.dart';
import 'package:dev_hub/features/membership/domain/entity/invitation_entity.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:dev_hub/features/profile/data/datasource/github_organization_datasource.dart';
import 'package:dev_hub/features/profile/data/datasource/profile_org_invitation_datasource.dart';
import 'package:dev_hub/features/profile/data/datasource/profile_remote_datasource.dart';
import 'package:dev_hub/features/profile/domain/entitiy/org_member_preview_entity.dart';
import 'package:dev_hub/features/profile/domain/params/user_params.dart';
import 'package:dev_hub/shared/data/datasources/media_storage_data_source.dart';
import 'package:fpdart/fpdart.dart';
import 'package:image_picker/image_picker.dart';

import '../../../auth/data/datasource/remote/auth_remote_database_interface.dart';
import '../../domain/repository/user_profile_repository.dart';

class UserProfileRepositoryImpl implements UserProfileRepository {
  final ProfileRemoteDataSource _remoteDataSource;
  final AuthRemoteDatabaseInterface _remoteDatabase;
  final GithubOrganizationDatasource _githubOrganizationDataSource;
  final ProfileOrgInvitationDatasource _profileOrgInvitationDataSource;
  final MediaStorageDataSource _mediaStorageDataSource;
  final MembershipFirestoreDatasource _membershipFirestoreDataSource;

  UserProfileRepositoryImpl({
    required ProfileRemoteDataSource remoteDataSource,
    required AuthRemoteDatabaseInterface remoteDatabase,
    required GithubOrganizationDatasource githubOrganizationDataSource,
    required ProfileOrgInvitationDatasource profileOrgInvitationDataSource,
    required MediaStorageDataSource mediaStorageDataSource,
    required MembershipFirestoreDatasource membershipFirestoreDataSource,
  }) : _remoteDataSource = remoteDataSource,
       _remoteDatabase = remoteDatabase,
       _githubOrganizationDataSource = githubOrganizationDataSource,
       _profileOrgInvitationDataSource = profileOrgInvitationDataSource,
       _mediaStorageDataSource = mediaStorageDataSource,
       _membershipFirestoreDataSource = membershipFirestoreDataSource;

  @override
  Future<Either<Failure, UserEntity>> editUserDetails(UserParams params) async {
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

      final stored = await _remoteDatabase.getUser(id: userModel.id);
      if (stored != null) {
        return Right(stored.copyWith(displayName: params.userName!));
      }
      return Right(userModel);
    } catch (e) {
      return Left(Failure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> updateProfilePicture({
    required XFile image,
  }) async {
    try {
      // Reuses the shared media storage to get a publicly reachable url.
      final avatarUrl = await _mediaStorageDataSource.saveImage(image);
      if (avatarUrl.trim().isEmpty) {
        return Left(Failure('Could not upload the selected picture'));
      }

      // Firebase Auth photoPath, so the picture survives session restores.
      final userModel = await _remoteDataSource.updatePhotoUrl(
        photoUrl: avatarUrl,
      );

      // Firestore avatarUrl, kept as the source of truth for the app.
      await _remoteDatabase.updateUser(
        userId: userModel.id,
        fields: {'avatarUrl': avatarUrl},
      );

      final stored = await _remoteDatabase.getUser(id: userModel.id);
      if (stored != null) {
        return Right(stored.copyWith(avatarUrl: avatarUrl));
      }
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
          .checkOrgMembershipStatus(orgName: orgName, userName: userName);
      return right(isMember);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, List<OrgMemberPreviewEntity>>> getOrgMembers({
    required String orgName,
  }) async {
    try {
      const perPage = 100;
      final members = <OrgMemberPreviewEntity>[];
      var page = 1;
      while (true) {
        final pageMembers = await _githubOrganizationDataSource.getOrgMembers(
          orgName: orgName,
          page: page,
          perPage: perPage,
        );
        members.addAll(pageMembers);
        if (pageMembers.length < perPage) break;
        page++;
      }
      return right(members);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, InvitationEntity>> sendOrgInvitation(
    InvitationParams params,
  ) async {
    try {
      final workspaceId = params.workspaceId ?? '';
      final githubInvitationResult = await _githubOrganizationDataSource
          .sendOrgInvitation(
            orgName: params.orgName!,
            inviteeId: params.inviteeId!,
            role: params.orgRole,
            workspaceId: workspaceId,
            invitedBy: params.invitedBy ?? '',
          );
      if (githubInvitationResult == null) {
        return left(Failure('Couldn\'t send invitation'));
      }
      if (workspaceId.isEmpty) {
        // Organization-level invitations are not tied to a workspace, so there
        // is no Workspaces/{id}/Invitations document to write.
        return right(githubInvitationResult);
      }
      final response = await _profileOrgInvitationDataSource.createInvitation(
        InvitationParams.toInvitationModel(
          githubInvitationResult,
        ).copyWith(workspaceId: workspaceId),
      );
      return right(response);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> removeOrgMember({
    required String orgName,
    required String username,
    bool pendingInvitation = false,
  }) async {
    try {
      if (pendingInvitation) {
        await _githubOrganizationDataSource.cancelOrgInvitation(
          orgName: orgName,
          username: username,
        );
        return right(null);
      }

      await _githubOrganizationDataSource.removeOrgMember(
        orgName: orgName,
        username: username,
      );
      await _membershipFirestoreDataSource.removeMemberFromAllWorkspaces(
        username: username,
      );
      return right(null);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }
}
