import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';

sealed class InviteMemberResult{}

class MemberAddedSuccess extends InviteMemberResult {
  final MemberEntity member;
  MemberAddedSuccess(this.member);
}