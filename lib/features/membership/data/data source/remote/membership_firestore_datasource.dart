import 'package:dev_hub/features/membership/data/model/member_model.dart';

abstract interface class MembershipFirestoreDatasource {
  Future<MemberModel> addMember(MemberModel member);
}