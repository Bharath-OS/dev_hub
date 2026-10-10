import 'package:dev_hub/features/membership/domain/entity/invited_user_entity.dart';
import 'package:dev_hub/features/membership/domain/entity/invite_member_result.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';

abstract interface class MembershipRepository {
  Future<Either<Failure, List<InvitedUserEntity>>> searchUser(
    String searchQuery,
  );

  Future<Either<Failure, bool>> checkRepoAccess({
    required String orgNameWithRepoName,
    required String username,
    required String userRole,
  });

  /// Grants or updates [params.userName]'s repository access for
  /// [params.repoName]. Handles the three access cases:
  ///  • already has the same role → returns success without calling GitHub,
  ///  • already has a different role → updates GitHub role + Firestore,
  ///  • no access yet → grants access + creates the Firestore member document.
  Future<Either<Failure, MemberAddedSuccess>> addRepositoryCollaborator(
    InvitationParams params,
  );

  /// Streams the members of [workspaceId] from Firestore.
  Future<Either<Failure, Stream<List<MemberEntity>>>> getWorkspaceMembers(
    String workspaceId,
  );
}
