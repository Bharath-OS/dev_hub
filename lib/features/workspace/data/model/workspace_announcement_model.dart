import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_announcement_entity.dart';

class WorkspaceAnnouncementModel {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final String createdByUid;
  final String createdByName;
  final bool pinned;

  const WorkspaceAnnouncementModel({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.createdByUid,
    required this.createdByName,
    this.pinned = true,
  });

  factory WorkspaceAnnouncementModel.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final createdAt = data['createdAt'];
    return WorkspaceAnnouncementModel(
      id: id,
      title: (data['title'] as String?) ?? '',
      body: (data['body'] as String?) ?? '',
      createdAt: createdAt is Timestamp
          ? createdAt.toDate()
          : DateTime.tryParse(createdAt?.toString() ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0),
      createdByUid: (data['createdByUid'] as String?) ?? '',
      createdByName: (data['createdByName'] as String?) ?? 'Member',
      pinned: data['pinned'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'body': body,
      'createdAt': Timestamp.fromDate(createdAt),
      'createdByUid': createdByUid,
      'createdByName': createdByName,
      'pinned': pinned,
    };
  }

  WorkspaceAnnouncementEntity toEntity() => WorkspaceAnnouncementEntity(
        id: id,
        title: title,
        body: body,
        createdAt: createdAt,
        createdByUid: createdByUid,
        createdByName: createdByName,
        pinned: pinned,
      );
}