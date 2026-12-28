import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/core/utils/debounce_event_transformer.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/membership/domain/entity/invited_user_entity.dart';
import 'package:dev_hub/features/membership/domain/entity/invtee_invite_result.dart';
import 'package:dev_hub/features/membership/domain/usecases/search_users_usecase.dart';
import 'package:dev_hub/features/membership/params/invitation_params.dart';
import 'package:dev_hub/features/profile/domain/entitiy/org_member_preview_entity.dart';
import 'package:dev_hub/features/profile/domain/params/user_params.dart';
import 'package:dev_hub/features/profile/domain/usecase/edit_user_details_usecase.dart';
import 'package:dev_hub/features/profile/domain/usecase/get_org_members_usecase.dart';
import 'package:dev_hub/features/profile/domain/usecase/invite_member_to_organization_use_case.dart';
import 'package:dev_hub/features/profile/domain/usecase/remove_org_member_usecase.dart';
import 'package:dev_hub/features/profile/domain/usecase/update_personal_info_usecase.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

part 'profile_event.dart';
part 'profile_state.dart';

const _inviteSearchDebounce = Duration(milliseconds: 400);

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final EditUserDetailsUsecase _editUserDetailsUsecase;
  final GetOrgMembersUseCase _getOrgMembersUseCase;
  final SearchUsersUseCase _searchUsersUseCase;
  final InviteMemberToOrganizationUseCase _inviteMemberToOrganizationUseCase;
  final UpdatePersonalInfoUsecase _updatePersonalInfoUsecase;
  final RemoveOrgMemberUseCase _removeOrgMemberUseCase;

  /// Cached copy of the last successfully loaded organization member list, so a
  /// removal can emit an updated list without a full reload flicker.
  List<OrgMemberPreviewEntity> _orgMembers = const [];

  ProfileBloc({
    required this._editUserDetailsUsecase,
    required this._getOrgMembersUseCase,
    required this._searchUsersUseCase,
    required this._inviteMemberToOrganizationUseCase,
    required this._updatePersonalInfoUsecase,
    required this._removeOrgMemberUseCase,
  }) : super(ProfileInitial()) {
    on<UpdateProfilePictureEvent>((event, emit) async {
      emit(ProfilePictureUpdating());
      try {
        final result = await _updatePersonalInfoUsecase.call(
          UpdatePersonalInfoParams(image: event.image),
        );
        result.fold(
          (failure) => emit(
            ProfilePictureUpdateFailure(failureMessage(failure)),
          ),
          (user) => emit(ProfilePictureUpdated(user)),
        );
      } catch (e) {
        emit(ProfilePictureUpdateFailure(failureMessage(e)));
      }
    });

    on<EditUsernameEvent>((event, emit) async {
      emit(UsernameUpdating());
      try {
        final result = await _editUserDetailsUsecase.call(
          UserParams(userName: event.newUsername),
        );
        result.fold(
          (failure) => emit(ProfileFailure(failureMessage(failure))),
          (user) => emit(UsernameUpdated(user, event.newUsername)),
        );
      } catch (e) {
        emit(ProfileFailure(failureMessage(e)));
      }
    });

    on<LoadOrgMembers>((event, emit) async {
      emit(OrgMembersLoading());
      try {
        final result = await _getOrgMembersUseCase.call(
          OrgMembersParams(orgName: event.orgName),
        );
        result.fold(
          (failure) => emit(OrgMembersLoadFailure(failureMessage(failure))),
          (members) {
            _orgMembers = members;
            emit(OrgMembersLoaded(event.orgName, members));
          },
        );
      } catch (e) {
        emit(OrgMembersLoadFailure(failureMessage(e)));
      }
    });

    on<RemoveOrgMember>((event, emit) async {
      emit(RemovingOrgMember());
      try {
        final result = await _removeOrgMemberUseCase.call(
          RemoveOrgMemberParams(
            orgName: event.orgName,
            username: event.username,
            pendingInvitation: event.pendingInvitation,
          ),
        );
        result.fold(
          (failure) =>
              emit(OrgMemberRemoveFailure(failureMessage(failure))),
          (_) {
            final target = event.username.toLowerCase();
            final remaining = _orgMembers
                .where(
                  (member) => member.githubUsername.toLowerCase() != target,
                )
                .toList();
            _orgMembers = remaining;
            emit(
              OrgMemberRemoved(
                orgName: event.orgName,
                removedUsername: event.username,
                pendingInvitation: event.pendingInvitation,
                members: remaining,
              ),
            );
          },
        );
      } catch (e) {
        emit(OrgMemberRemoveFailure(failureMessage(e)));
      }
    });

    on<SearchInviteCandidates>(
      (event, emit) async {
        final query = event.query.trim();
        if (query.isEmpty) {
          emit(InviteCandidatesSearchCleared());
          return;
        }
        emit(SearchingInviteCandidates());
        final result = await _searchUsersUseCase.call(query);
        result.fold(
          (failure) =>
              emit(InviteCandidateSearchFailure(failureMessage(failure))),
          (users) => emit(
            users.isEmpty
                ? NoInviteCandidatesFound()
                : InviteCandidatesFound(users),
          ),
        );
      },
      transformer: debounce(
        _inviteSearchDebounce,
        bypass: (SearchInviteCandidates event) => event.query.trim().isEmpty,
      ),
    );

    on<InviteMembersToOrganization>((event, emit) async {
      if (event.invitees.isEmpty) return;
      emit(InvitingOrgMembers());
      final results = <InviteeInviteResult>[];
      for (final user in event.invitees) {
        final inviteResult = await _inviteMemberToOrganizationUseCase.call(
          InvitationParams(
            orgName: event.orgName,
            userName: user.username,
            inviteeId: user.inviteeId,
            invitedBy: event.invitedBy,
          ),
        );
        inviteResult.fold(
          (failure) => results.add(
            InviteeInviteResult(
              username: user.username,
              success: false,
              message: failureMessage(failure),
            ),
          ),
          (_) => results.add(
            InviteeInviteResult(
              username: user.username,
              success: true,
              message: 'Organization invitation sent',
            ),
          ),
        );
      }
      final successCount = results.where((r) => r.success).length;
      final failureCount = results.length - successCount;
      if (successCount == 0) {
        final errorMessages = results
            .map((r) => '${r.username}: ${r.message}')
            .join('\n');
        emit(OrgMembersInviteFailure(errorMessages));
      } else {
        emit(
          OrgMembersInviteSuccess(
            results: results,
            successCount: successCount,
            failureCount: failureCount,
          ),
        );
      }
    });
  }
}
