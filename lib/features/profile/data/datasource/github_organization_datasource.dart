import 'package:dev_hub/core/constants/api_endpoints.dart';
import 'package:dev_hub/core/constants/org_roles.dart';
import 'package:dev_hub/core/params/api_params.dart';
import 'package:dev_hub/features/membership/data/model/invitation_model.dart';
import 'package:dev_hub/features/membership/domain/entity/invitation_entity.dart';
import 'package:dev_hub/features/profile/data/model/org_member_preview_model.dart';
import 'package:dev_hub/shared/data/datasources/remote/api_client.dart';
import '../../../../../core/utils/api_response_validator.dart';

abstract interface class GithubOrganizationDatasource {
  Future<bool> checkOrgMembershipStatus({
    required String orgName,
    required String userName,
  });

  Future<List<OrgMemberPreviewModel>> getOrgMembers({
    required String orgName,
    int page,
    int perPage,
  });

  Future<InvitationEntity?> sendOrgInvitation({
    required int inviteeId,
    required String orgName,
    required OrgRoles role,
    required String workspaceId,
    required String invitedBy,
    List<int>? teamIds,
  });
}

class GithubOrganizationDatasourceImpl implements GithubOrganizationDatasource {
  final ApiClientInterface _apiClient;
  final ApiEndpoints _apiEndpoints;
  GithubOrganizationDatasourceImpl({
    required this._apiClient,
    required this._apiEndpoints,
  });

  @override
  Future<bool> checkOrgMembershipStatus({
    required String orgName,
    required String userName,
  }) async {
    try {
      final params = ApiParams(
        endpoint: _apiEndpoints.checkOrgMembershipStatusEndpoint(
          orgName: orgName,
          username: userName,
        ),
      );
      final result = await _apiClient.get(params);

      return result.fold((error) => throw (Exception(error.message)), (
        response,
      ) {
        // GitHub returns 204 if the user is a member, 404 if not.
        final apiResponse = ApiResponseValidator.validate(
          response,
          validCodes: [204, 404],
        );
        return apiResponse.fold((error) => throw error, (response) {
          if (response.statusCode == 204) return true;
          return false;
        });
      });
    } catch (error) {
      rethrow;
    }
  }

  @override
  Future<List<OrgMemberPreviewModel>> getOrgMembers({
    required String orgName,
    int page = 1,
    int perPage = 100,
  }) async {
    final params = ApiParams(
      endpoint: _apiEndpoints.getOrgMembersEndpoint(orgName: orgName),
      queryParams: {'page': '$page', 'per_page': '$perPage'},
    );

    final result = await _apiClient.get(params);

    return result.fold((failure) => throw failure, (response) {
      final validated = ApiResponseValidator.validate(response);
      return validated.fold((failure) => throw failure, (res) {
        final data = res.data;
        if (data is! List) return <OrgMemberPreviewModel>[];
        return data
            .whereType<Map<String, dynamic>>()
            .map(OrgMemberPreviewModel.fromMap)
            .toList();
      });
    });
  }

  @override
  Future<InvitationEntity?> sendOrgInvitation({
    required int inviteeId,
    required OrgRoles role,
    required String orgName,
    required String workspaceId,
    required String invitedBy,
    List<int>? teamIds,
  }) async {
    final Map<String, dynamic> data = {};
    data['invitee_id'] = inviteeId;
    data['role'] = role.apiValue;
    data['team_ids'] = teamIds ?? [];
    final apiParams = ApiParams(
      endpoint: _apiEndpoints.sendOrgInvitationEndpoint(orgName: orgName),
      data: data,
    );

    final result = await _apiClient.post(apiParams);
    return result.fold((failure) => throw failure, (response) {
      final apiResponse = ApiResponseValidator.validate(response);
      return apiResponse.fold((error) => throw error, (response) {
        if (response.statusCode == 201 && response.data != null) {
          return InvitationModel.fromMap(
            map: response.data as Map<String, dynamic>,
            workspaceId: workspaceId,
            orgName: orgName,
            inviteeId: inviteeId,
            invitedBy: invitedBy,
          );
        }
        return null;
      });
    });
  }
}
