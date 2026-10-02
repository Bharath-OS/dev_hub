import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/membership/domain/entity/invitation_entity.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:dev_hub/features/profile/domain/entitiy/org_member_preview_entity.dart';
import 'package:fpdart/fpdart.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/errors/failures.dart';
import '../params/user_params.dart';

abstract interface class UserProfileRepository {
  Future<Either<Failure, UserEntity>> editUserDetails(UserParams params);

  /// Uploads [image] to media storage, writes the resulting url to the Firebase
  /// Auth photoPath and the Firestore avatarUrl, and returns the updated user.
  Future<Either<Failure, UserEntity>> updateProfilePicture({
    required XFile image,
  });

  Future<Either<Failure, bool>> checkMembership({
    required String orgName,
    required String userName,
  });

  Future<Either<Failure, InvitationEntity>> sendOrgInvitation(
    InvitationParams params,
  );

  Future<Either<Failure, List<OrgMemberPreviewEntity>>> getOrgMembers({
    required String orgName,
  });
}
