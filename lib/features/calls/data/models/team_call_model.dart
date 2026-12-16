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
  final String calleeUid;
  final String calleeName;
  final CallMediaType mediaType;
  final TeamCallStatus status;
  final DateTime createdAt;
  final DateTime? answeredAt;
  final DateTime? endedAt;
  final int? durationSeconds;

  const TeamCallModel({
    required this.id,
    required this.workspaceId,
    required this.teamId,
    required this.channelName,
    required this.callerUid,
    required this.callerName,
    required this.calleeUid,
    required this.calleeName,
    required this.mediaType,
    required this.status,
    required this.createdAt,
    this.answeredAt,
    this.endedAt,
    this.durationSeconds,
  });

  factory TeamCallModel.fromFirestore(String id, Map<String, dynamic> data) {
    return TeamCallModel(
      id: id,
      workspaceId: (data['workspaceId'] ?? '').toString(),
      teamId: (data['teamId'] ?? '').toString(),
      channelName: (data['channelName'] ?? '').toString(),
      callerUid: (data['callerUid'] ?? '').toString(),
      callerName: (data['callerName'] ?? '').toString(),
      calleeUid: (data['calleeUid'] ?? '').toString(),
      calleeName: (data['calleeName'] ?? '').toString(),
      mediaType: (data['mediaType'] ?? 'voice') == 'video'
          ? CallMediaType.video
          : CallMediaType.voice,
      status: TeamCallStatusX.fromFirestore(data['status'] as String?),
      createdAt: _readTime(data['createdAt']),
      answeredAt: data['answeredAt'] != null
          ? _readTime(data['answeredAt'])
          : null,
      endedAt:
          data['endedAt'] != null ? _readTime(data['endedAt']) : null,
      durationSeconds: (data['durationSeconds'] as num?)?.toInt(),
    );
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
      'calleeUid': calleeUid,
      'calleeName': calleeName,
      'mediaType': mediaType == CallMediaType.video ? 'video' : 'voice',
      'status': status.firestoreValue,
      'createdAt': Timestamp.fromDate(createdAt),
      if (answeredAt != null) 'answeredAt': Timestamp.fromDate(answeredAt!),
      if (endedAt != null) 'endedAt': Timestamp.fromDate(endedAt!),
      if (durationSeconds != null) 'durationSeconds': durationSeconds,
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
      calleeUid: calleeUid,
      calleeName: calleeName,
      mediaType: mediaType,
      status: status,
      createdAt: createdAt,
      answeredAt: answeredAt,
      endedAt: endedAt,
      durationSeconds: durationSeconds,
    );
  }

  TeamCallEntity toEntity() => TeamCallEntity(
        id: id,
        workspaceId: workspaceId,
        teamId: teamId,
        channelName: channelName,
        callerUid: callerUid,
        callerName: callerName,
        calleeUid: calleeUid,
        calleeName: calleeName,
        mediaType: mediaType,
        status: status,
        createdAt: createdAt,
        answeredAt: answeredAt,
        endedAt: endedAt,
        durationSeconds: durationSeconds,
      );
}