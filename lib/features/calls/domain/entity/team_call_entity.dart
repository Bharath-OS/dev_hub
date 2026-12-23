import 'package:dev_hub/features/calls/domain/call_types.dart';

class TeamCallEntity {
  final String id;
  final String workspaceId;
  final String teamId;
  final String channelName;
  final String callerUid;
  final String callerName;
  final String callerAvatarUrl;
  final String calleeUid;
  final String calleeName;
  final String calleeAvatarUrl;
  final CallMediaType mediaType;
  final TeamCallStatus status;
  final DateTime createdAt;
  final DateTime? answeredAt;
  final DateTime? endedAt;
  final int? durationSeconds;
  final TeamCallInviteMode inviteMode;
  final List<String> inviteeUids;
  final List<String> inviteeNames;
  final List<String> inviteeAvatarUrls;
  final String? teamDisplayName;
  final Map<String, String> participantResponses;

  const TeamCallEntity({
    required this.id,
    required this.workspaceId,
    required this.teamId,
    required this.channelName,
    required this.callerUid,
    required this.callerName,
    this.callerAvatarUrl = '',
    required this.calleeUid,
    required this.calleeName,
    this.calleeAvatarUrl = '',
    required this.mediaType,
    required this.status,
    required this.createdAt,
    this.answeredAt,
    this.endedAt,
    this.durationSeconds,
    this.inviteMode = TeamCallInviteMode.oneToOne,
    this.inviteeUids = const [],
    this.inviteeNames = const [],
    this.inviteeAvatarUrls = const [],
    this.teamDisplayName,
    this.participantResponses = const {},
  });

  List<String> get effectiveInviteeUids {
    if (inviteeUids.isNotEmpty) return inviteeUids;
    if (calleeUid.isNotEmpty) return [calleeUid];
    return const [];
  }

  bool get isGroupCall =>
      inviteMode == TeamCallInviteMode.entireTeam ||
      inviteMode == TeamCallInviteMode.selectedMembers ||
      effectiveInviteeUids.length > 1;

  String displayTitleForCaller() {
    if (isGroupCall) {
      return teamDisplayName?.trim().isNotEmpty == true
          ? teamDisplayName!
          : 'Team call';
    }
    return calleeName;
  }

  String displayTitleForCallee() => callerName;

  String avatarUrlForUid(String uid) {
    if (uid.isEmpty) return '';
    if (uid == callerUid) return callerAvatarUrl;
    if (uid == calleeUid) return calleeAvatarUrl;
    final index = inviteeUids.indexOf(uid);
    if (index >= 0 && index < inviteeAvatarUrls.length) {
      return inviteeAvatarUrls[index];
    }
    return '';
  }

  String remoteAvatarUrlFor(String localUid) {
    if (isGroupCall) return '';
    if (localUid == callerUid) return calleeAvatarUrl;
    return callerAvatarUrl;
  }

  bool involvesUid(String uid) =>
      callerUid == uid ||
      calleeUid == uid ||
      effectiveInviteeUids.contains(uid);

  bool get isRinging => status == TeamCallStatus.ringing;

  TeamCallEntity copyWith({
    TeamCallStatus? status,
    DateTime? answeredAt,
    DateTime? endedAt,
    int? durationSeconds,
    Map<String, String>? participantResponses,
  }) {
    return TeamCallEntity(
      id: id,
      workspaceId: workspaceId,
      teamId: teamId,
      channelName: channelName,
      callerUid: callerUid,
      callerName: callerName,
      callerAvatarUrl: callerAvatarUrl,
      calleeUid: calleeUid,
      calleeName: calleeName,
      calleeAvatarUrl: calleeAvatarUrl,
      mediaType: mediaType,
      status: status ?? this.status,
      createdAt: createdAt,
      answeredAt: answeredAt ?? this.answeredAt,
      endedAt: endedAt ?? this.endedAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      inviteMode: inviteMode,
      inviteeUids: inviteeUids,
      inviteeNames: inviteeNames,
      inviteeAvatarUrls: inviteeAvatarUrls,
      teamDisplayName: teamDisplayName,
      participantResponses: participantResponses ?? this.participantResponses,
    );
  }
}
