part of 'watch_members_bloc.dart';

sealed class WatchMembersState extends Equatable {
  const WatchMembersState();
}

final class WatchMembersInitial extends WatchMembersState {
  @override
  List<Object> get props => [];
}

final class WatchMembersFailure extends WatchMembersState {
  final String message;
  const WatchMembersFailure(this.message);

  @override
  List<Object?> get props => [message];
}

final class MembersLoadingState extends WatchMembersState {
  @override
  List<Object?> get props => [];
}

final class MembersLoaded extends WatchMembersState {
  final List<MemberEntity> members;

  const MembersLoaded(this.members);

  @override
  List<Object?> get props => [members];
}