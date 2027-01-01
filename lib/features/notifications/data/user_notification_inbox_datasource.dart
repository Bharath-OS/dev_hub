import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';

class InboxNotification {
  final String id;
  final String type;
  final String title;
  final String body;
  final String workspaceId;
  final String teamId;
  final String taskId;
  final String milestoneId;
  final String callId;
  final String messageId;
  final bool read;
  final DateTime createdAt;

  const InboxNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.workspaceId,
    required this.teamId,
    required this.taskId,
    this.milestoneId = '',
    required this.callId,
    required this.messageId,
    required this.read,
    required this.createdAt,
  });

  factory InboxNotification.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final created = data['createdAt'];
    return InboxNotification(
      id: id,
      type: (data['type'] ?? '').toString(),
      title: (data['title'] ?? '').toString(),
      body: (data['body'] ?? '').toString(),
      workspaceId: (data['workspaceId'] ?? '').toString(),
      teamId: (data['teamId'] ?? '').toString(),
      taskId: (data['taskId'] ?? '').toString(),
      milestoneId: (data['milestoneId'] ?? '').toString(),
      callId: (data['callId'] ?? '').toString(),
      messageId: (data['messageId'] ?? '').toString(),
      read: data['read'] == true,
      createdAt: created is Timestamp
          ? created.toDate()
          : DateTime.tryParse(created?.toString() ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, String> toPayload() {
    return {
      'type': type,
      if (workspaceId.isNotEmpty) 'workspaceId': workspaceId,
      if (teamId.isNotEmpty) 'teamId': teamId,
      if (taskId.isNotEmpty) 'taskId': taskId,
      if (milestoneId.isNotEmpty) 'milestoneId': milestoneId,
      if (callId.isNotEmpty) 'callId': callId,
      if (messageId.isNotEmpty) 'messageId': messageId,
    };
  }
}

class UserNotificationInboxDatasource {
  UserNotificationInboxDatasource({this._firestore});

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String uid) {
    return _db.collection('Users').doc(uid).collection('Notifications');
  }

  Stream<List<InboxNotification>> watch(String uid) {
    return _col(uid)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => InboxNotification.fromFirestore(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> markRead({required String uid, required String notificationId}) {
    return withWriteTimeout(
      () => _col(uid).doc(notificationId).update({'read': true}),
    );
  }

  Stream<int> watchUnreadCount(String uid) {
    return watch(uid).map((items) => items.where((item) => !item.read).length);
  }
}
