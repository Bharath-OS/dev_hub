part of 'profile_bloc.dart';

sealed class ProfileEvent {
  const ProfileEvent();
}

final class EditUsernameEvent extends ProfileEvent {
  final String newUsername;
  const EditUsernameEvent(this.newUsername);
}

final class UpdateProfilePictureEvent extends ProfileEvent {
  final XFile image;
  const UpdateProfilePictureEvent(this.image);
}

final class LoadOrgMembers extends ProfileEvent {
  final String orgName;
  const LoadOrgMembers({required this.orgName});
}

final class SearchInviteCandidates extends ProfileEvent {
  final String query;
  const SearchInviteCandidates(this.query);
}

final class InviteMembersToOrganization extends ProfileEvent {
  final String orgName;
  final String invitedBy;
  final List<InvitedUserEntity> invitees;

  const InviteMembersToOrganization({
    required this.orgName,
    required this.invitedBy,
    required this.invitees,
  });
}

final class RemoveOrgMember extends ProfileEvent {
  final String orgName;
  final String username;
  final bool pendingInvitation;

  const RemoveOrgMember({
    required this.orgName,
    required this.username,
    this.pendingInvitation = false,
  });
}
