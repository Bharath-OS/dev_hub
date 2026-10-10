part of 'profile_bloc.dart';

sealed class ProfileState extends Equatable {
  const ProfileState();
}

final class ProfileInitial extends ProfileState {
  @override
  List<Object?> get props => [];
}

final class UsernameUpdating extends ProfileState {
  @override
  List<Object?> get props => [];
}

final class UsernameUpdated extends ProfileState {
  final UserEntity user;
  final String newUsername;
  const UsernameUpdated(this.user, this.newUsername);

  @override
  List<Object?> get props => [user, newUsername];
}

final class ProfileFailure extends ProfileState {
  final String error;
  const ProfileFailure(this.error);

  @override
  List<Object?> get props => [error];
}

final class ProfilePictureUpdating extends ProfileState {
  @override
  List<Object?> get props => [];
}

final class ProfilePictureUpdated extends ProfileState {
  final UserEntity user;
  const ProfilePictureUpdated(this.user);

  @override
  List<Object?> get props => [user];
}

final class ProfilePictureUpdateFailure extends ProfileState {
  final String error;
  const ProfilePictureUpdateFailure(this.error);

  @override
  List<Object?> get props => [error];
}

final class OrgMembersLoading extends ProfileState {
  @override
  List<Object?> get props => [];
}

final class OrgMembersLoaded extends ProfileState {
  final String orgName;
  final List<OrgMemberPreviewEntity> members;

  const OrgMembersLoaded(this.orgName, this.members);

  @override
  List<Object?> get props => [orgName, members];
}

final class OrgMembersLoadFailure extends ProfileState {
  final String error;
  const OrgMembersLoadFailure(this.error);

  @override
  List<Object?> get props => [error];
}

final class InviteCandidatesSearchCleared extends ProfileState {
  @override
  List<Object?> get props => [];
}

final class SearchingInviteCandidates extends ProfileState {
  @override
  List<Object?> get props => [];
}

final class NoInviteCandidatesFound extends ProfileState {
  @override
  List<Object?> get props => [];
}

final class InviteCandidateSearchFailure extends ProfileState {
  final String error;
  const InviteCandidateSearchFailure(this.error);

  @override
  List<Object?> get props => [error];
}

final class InviteCandidatesFound extends ProfileState {
  final List<InvitedUserEntity> users;

  const InviteCandidatesFound(this.users);

  @override
  List<Object?> get props => [users];
}

final class InvitingOrgMembers extends ProfileState {
  @override
  List<Object?> get props => [];
}

final class OrgMembersInviteSuccess extends ProfileState {
  final int successCount;
  final int failureCount;
  final List<InviteeInviteResult> results;

  const OrgMembersInviteSuccess({
    required this.results,
    required this.successCount,
    required this.failureCount,
  });

  @override
  List<Object?> get props => [results, successCount, failureCount];
}

final class OrgMembersInviteFailure extends ProfileState {
  final String message;
  const OrgMembersInviteFailure(this.message);

  @override
  List<Object?> get props => [message];
}

final class RemovingOrgMember extends ProfileState {
  @override
  List<Object?> get props => [];
}

final class OrgMemberRemoved extends ProfileState {
  final String orgName;
  final String removedUsername;
  final bool pendingInvitation;
  final List<OrgMemberPreviewEntity> members;

  const OrgMemberRemoved({
    required this.orgName,
    required this.removedUsername,
    required this.members,
    this.pendingInvitation = false,
  });

  @override
  List<Object?> get props => [
    orgName,
    removedUsername,
    pendingInvitation,
    members,
  ];
}

final class OrgMemberRemoveFailure extends ProfileState {
  final String error;
  const OrgMemberRemoveFailure(this.error);

  @override
  List<Object?> get props => [error];
}
