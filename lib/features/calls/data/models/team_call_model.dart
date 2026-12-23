import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';

class TeamCallModel {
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

  const TeamCallModel({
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

  factory TeamCallModel.fromFirestore(String id, Map<String, dynamic> data) {
    final responsesRaw = data['participantResponses'];
    final responses = <String, String>{};
    if (responsesRaw is Map) {
      for (final entry in responsesRaw.entries) {
        responses[entry.key.toString()] = entry.value.toString();
      }
    }

    final inviteeUidsRaw = data['inviteeUids'];
    final inviteeNamesRaw = data['inviteeNames'];

    return TeamCallModel(
      id: id,
      workspaceId: (data['workspaceId'] ?? '').toString(),
      teamId: (data['teamId'] ?? '').toString(),
      channelName: (data['channelName'] ?? '').toString(),
      callerUid: (data['callerUid'] ?? '').toString(),
      callerName: (data['callerName'] ?? '').toString(),
      callerAvatarUrl: (data['callerAvatarUrl'] ?? '').toString(),
      calleeUid: (data['calleeUid'] ?? '').toString(),
      calleeName: (data['calleeName'] ?? '').toString(),
      calleeAvatarUrl: (data['calleeAvatarUrl'] ?? '').toString(),
      mediaType: (data['mediaType'] ?? 'voice') == 'video'
          ? CallMediaType.video
          : CallMediaType.voice,
      status: TeamCallStatusX.fromFirestore(data['status'] as String?),
      createdAt: _readTime(data['createdAt']),
      answeredAt: data['answeredAt'] != null
          ? _readTime(data['answeredAt'])
          : null,
      endedAt: data['endedAt'] != null ? _readTime(data['endedAt']) : null,
      durationSeconds: (data['durationSeconds'] as num?)?.toInt(),
      inviteMode: TeamCallInviteModeX.fromFirestore(
        data['inviteMode'] as String?,
      ),
      inviteeUids: _readStringList(inviteeUidsRaw),
      inviteeNames: _readStringList(inviteeNamesRaw),
      inviteeAvatarUrls: _readAlignedStringList(data['inviteeAvatarUrls']),
      teamDisplayName: (data['teamDisplayName'] as String?)?.trim(),
      participantResponses: responses,
    );
  }

  static List<String> _readStringList(dynamic value) {
    if (value is! List) return const [];
    return value.map((e) => e.toString()).where((s) => s.isNotEmpty).toList();
  }

  static List<String> _readAlignedStringList(dynamic value) {
    if (value is! List) return const [];
    return value.map((e) => e.toString()).toList();
  }

  static DateTime _readTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.tryParse(value?.toString() ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0);
  }

  Map<String, dynamic> toFirestore() {
    return {
      'workspaceId': workspaceId,
      'teamId': teamId,
      'channelName': channelName,
      'callerUid': callerUid,
      'callerName': callerName,
      if (callerAvatarUrl.isNotEmpty) 'callerAvatarUrl': callerAvatarUrl,
      'calleeUid': calleeUid,
      'calleeName': calleeName,
      if (calleeAvatarUrl.isNotEmpty) 'calleeAvatarUrl': calleeAvatarUrl,
      'mediaType': mediaType == CallMediaType.video ? 'video' : 'voice',
      'status': status.firestoreValue,
      'createdAt': Timestamp.fromDate(createdAt),
      if (answeredAt != null) 'answeredAt': Timestamp.fromDate(answeredAt!),
      if (endedAt != null) 'endedAt': Timestamp.fromDate(endedAt!),
      if (durationSeconds != null) 'durationSeconds': durationSeconds,
      if (inviteMode != TeamCallInviteMode.oneToOne)
        'inviteMode': inviteMode.firestoreValue,
      if (inviteeUids.isNotEmpty) 'inviteeUids': inviteeUids,
      if (inviteeNames.isNotEmpty) 'inviteeNames': inviteeNames,
      if (inviteeAvatarUrls.isNotEmpty) 'inviteeAvatarUrls': inviteeAvatarUrls,
      if (teamDisplayName != null && teamDisplayName!.isNotEmpty)
        'teamDisplayName': teamDisplayName,
      if (participantResponses.isNotEmpty)
        'participantResponses': participantResponses,
    };
  }

  TeamCallModel copyWith({String? id}) {
    return TeamCallModel(
      id: id ?? this.id,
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
      status: status,
      createdAt: createdAt,
      answeredAt: answeredAt,
      endedAt: endedAt,
      durationSeconds: durationSeconds,
      inviteMode: inviteMode,
      inviteeUids: inviteeUids,
      inviteeNames: inviteeNames,
      inviteeAvatarUrls: inviteeAvatarUrls,
      teamDisplayName: teamDisplayName,
      participantResponses: participantResponses,
    );
  }

  TeamCallEntity toEntity() => TeamCallEntity(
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
    status: status,
    createdAt: createdAt,
    answeredAt: answeredAt,
    endedAt: endedAt,
    durationSeconds: durationSeconds,
    inviteMode: inviteMode,
    inviteeUids: inviteeUids,
    inviteeNames: inviteeNames,
    inviteeAvatarUrls: inviteeAvatarUrls,
    teamDisplayName: teamDisplayName,
    participantResponses: participantResponses,
  );
}
