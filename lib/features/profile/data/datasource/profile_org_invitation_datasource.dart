import 'package:dev_hub/core/params/firestore_params.dart';
import 'package:dev_hub/features/membership/data/model/invitation_model.dart';
import 'package:dev_hub/shared/data/datasources/remote/firestore_service.dart';

abstract interface class ProfileOrgInvitationDatasource {
  Future<InvitationModel> createInvitation(InvitationModel invitation);
}

class ProfileOrgInvitationDatasourceImpl
    implements ProfileOrgInvitationDatasource {
  final FirestoreService _firestoreService;

  ProfileOrgInvitationDatasourceImpl({required this._firestoreService});

  @override
  Future<InvitationModel> createInvitation(
    InvitationModel invitationDocument,
  ) async {
    try {
      final params = FirestoreParams(
        collectionPath:
            "Workspaces/${invitationDocument.workspaceId}/Invitations",
        data: invitationDocument.toMap(),
      );
      await _firestoreService.create(params);
      return invitationDocument.copyWith(sentAt: DateTime.now());
    } catch (error) {
      throw Exception(error.toString());
    }
  }
}