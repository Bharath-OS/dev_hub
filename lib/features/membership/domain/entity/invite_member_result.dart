import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';

sealed class InviteMemberResult{}

class MemberAddedSuccess extends InviteMemberResult {
  final MemberEntity member;

  /// Short outcome text shown in the invite result, e.g. "granted access",
  /// "role updated", or "already has this access".
  final String message;
  MemberAddedSuccess(this.member, {this.message = 'Member added to workspace.'});
}