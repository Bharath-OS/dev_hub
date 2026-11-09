import 'package:dev_hub/core/constants/api_endpoints.dart';
import 'package:dev_hub/core/constants/org_roles.dart';
import 'package:dev_hub/core/errors/failures.dart';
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

  /// Removes [username] from the organization. Idempotent: a 404 (not a member)
  /// is treated as success so the caller can still clean up local records.
  Future<void> removeOrgMember({
    required String orgName,
    required String username,
  });

  /// Cancels the organization's pending invitation for [username], if any.
  Future<void> cancelOrgInvitation({
    required String orgName,
    required String username,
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

      return await result.fold((error) => throw (Exception(error.message)), (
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
    // Member payloads omit `role`. Fetch admins and members separately so we
    // can label each row correctly.
    final admins = await _getOrgMembersByRole(
      orgName: orgName,
      role: 'admin',
      page: page,
      perPage: perPage,
    );
    final members = await _getOrgMembersByRole(
      orgName: orgName,
      role: 'member',
      page: page,
      perPage: perPage,
    );

    final seen = <String>{};
    return [
      ...admins,
      ...members,
    ].where((member) => seen.add(member.githubUsername.toLowerCase())).toList();
  }

  Future<List<OrgMemberPreviewModel>> _getOrgMembersByRole({
    required String orgName,
    required String role,
    required int page,
    required int perPage,
  }) async {
    final params = ApiParams(
      endpoint: _apiEndpoints.getOrgMembersEndpoint(orgName: orgName),
      queryParams: {
        'page': '$page',
        'per_page': '$perPage',
        'role': role,
      },
    );

    final result = await _apiClient.get(params);

    return result.fold((failure) => throw failure, (response) {
      final validated = ApiResponseValidator.validate(response);
      return validated.fold((failure) => throw failure, (res) {
        final data = res.data;
        if (data is! List) return <OrgMemberPreviewModel>[];
        return data
            .whereType<Map<String, dynamic>>()
            .map((map) => OrgMemberPreviewModel.fromMap(map, roleLabel: role))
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

  @override
  Future<void> removeOrgMember({
    required String orgName,
    required String username,
  }) async {
    final params = ApiParams(
      endpoint: _apiEndpoints.removeOrgMemberEndpoint(
        orgName: orgName,
        username: username,
      ),
    );
    final result = await _apiClient.delete(params);
    result.fold((failure) => throw failure, (response) {
      // 204 once removed, 404 when they are not (or no longer) a member. Both
      // are acceptable end states, so validate them as success.
      ApiResponseValidator.validate(
        response,
        validCodes: [204, 404],
      ).fold((failure) => throw failure, (_) {});
    });
  }

  @override
  Future<void> cancelOrgInvitation({
    required String orgName,
    required String username,
  }) async {
    final invitationId = await _findPendingInvitationId(
      orgName: orgName,
      username: username,
    );
    if (invitationId == null) {
      throw Failure('No pending invitation found for @$username.');
    }

    final params = ApiParams(
      endpoint: _apiEndpoints.cancelOrgInvitationEndpoint(
        orgName: orgName,
        invitationId: invitationId,
      ),
    );
    final result = await _apiClient.delete(params);
    result.fold((failure) => throw failure, (response) {
      ApiResponseValidator.validate(
        response,
        validCodes: [204, 404],
      ).fold((failure) => throw failure, (_) {});
    });
  }

  /// Walks the organization's pending invitations and returns the id of the
  /// invitation whose invitee login matches [username], or null if none match.
  Future<int?> _findPendingInvitationId({
    required String orgName,
    required String username,
  }) async {
    const perPage = 100;
    var page = 1;
    final target = username.toLowerCase();

    while (true) {
      final params = ApiParams(
        endpoint: _apiEndpoints.listOrgInvitationsEndpoint(orgName: orgName),
        queryParams: {'page': '$page', 'per_page': '$perPage'},
      );
      final result = await _apiClient.get(params);
      final invitations = result.fold<List<Map<String, dynamic>>>(
        (failure) => throw failure,
        (response) {
          final validated = ApiResponseValidator.validate(response);
          return validated.fold((failure) => throw failure, (res) {
            final data = res.data;
            if (data is! List) return <Map<String, dynamic>>[];
            return data.whereType<Map<String, dynamic>>().toList();
          });
        },
      );

      for (final invitation in invitations) {
        final invitee = invitation['invitee'];
        final login = invitee is Map ? invitee['login'] as String? : null;
        if (login != null && login.toLowerCase() == target) {
          return (invitation['id'] as num?)?.toInt();
        }
      }

      if (invitations.length < perPage) break;
      page++;
    }

    return null;
  }
}
