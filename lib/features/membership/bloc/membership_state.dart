part of 'membership_bloc.dart';

sealed class MembershipState extends Equatable {
  const MembershipState();
}

final class MembershipInitial extends MembershipState {
  @override
  List<Object> get props => [];
}

abstract class InvitationStates extends MembershipState {}

class InvitingMembersState extends InvitationStates {
  @override
  List<Object?> get props => [];
}

class InviteFailureState extends MembershipState {
  final String message;
  const InviteFailureState(this.message);

  @override
  List<Object?> get props => [message];
}

class InviteMemberSuccess extends MembershipState {
  final int successCount;
  final int failureCount;
  final List<InviteeInviteResult> results;

  const InviteMemberSuccess({
    required this.results,
    required this.successCount,
    required this.failureCount,
  });
  @override
  List<Object?> get props => [results, successCount, failureCount];
}

class TeamMemberActionInProgress extends MembershipState {
  @override
  List<Object?> get props => [];
}

class TeamMemberActionSuccess extends MembershipState {
  final String message;

  const TeamMemberActionSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

class TeamMemberActionFailure extends MembershipState {
  final String message;

  const TeamMemberActionFailure(this.message);

  @override
  List<Object?> get props => [message];
}
