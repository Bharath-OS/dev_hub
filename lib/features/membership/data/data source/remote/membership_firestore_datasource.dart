import 'package:dev_hub/features/membership/data/model/member_model.dart';

abstract interface class MembershipFirestoreDatasource {
  Future<MemberModel> addMember(MemberModel member);

  /// Looks up an already-granted member of [workspaceId] by GitHub [username].
  /// Returns null when the member has no document yet.
  Future<MemberModel?> findMemberByUsername({
    required String workspaceId,
    required String username,
  });

  /// Updates only the `role` field of an existing member document.
  Future<void> updateMemberRole({
    required String workspaceId,
    required String uid,
    required String role,
  });
}