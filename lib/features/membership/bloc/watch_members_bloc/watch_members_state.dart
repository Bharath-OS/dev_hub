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
  final String workspaceId;
  const MembersLoadingState({this.workspaceId = ''});

  @override
  List<Object?> get props => [workspaceId];
}

final class MembersLoaded extends WatchMembersState {
  final List<MemberEntity> members;
  final String workspaceId;

  const MembersLoaded(this.members, {this.workspaceId = ''});

  @override
  List<Object?> get props => [members, workspaceId];
}

extension WatchMembersStateScope on WatchMembersState {
  /// True when this state is known to belong to a different workspace.
  bool isForOtherWorkspace(String id) {
    if (id.isEmpty) return false;
    bool other(String known) => known.isNotEmpty && known != id;
    return switch (this) {
      MembersLoadingState(:final workspaceId) => other(workspaceId),
      MembersLoaded(:final workspaceId, :final members) =>
        workspaceId.isNotEmpty
            ? other(workspaceId)
            : members.any((m) => other(m.workspaceId)),
      _ => false,
    };
  }
}