import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';

class TeamChatReadState {
  final String lastReadMessageId;
  final Set<String> visitedMentionIds;

  const TeamChatReadState({
    this.lastReadMessageId = '',
    this.visitedMentionIds = const {},
  });
}

class TeamChatReadDatasource {
  TeamChatReadDatasource({this._firestore});

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _doc({
    required String uid,
    required String workspaceId,
    required String teamId,
  }) {
    return _db
        .collection('Users')
        .doc(uid)
        .collection('TeamChatReads')
        .doc('${workspaceId}_$teamId');
  }

  Future<TeamChatReadState> load({
    required String uid,
    required String workspaceId,
    required String teamId,
  }) async {
    final snap = await _doc(
      uid: uid,
      workspaceId: workspaceId,
      teamId: teamId,
    ).get();
    final data = snap.data();
    if (data == null) return const TeamChatReadState();
    final visited = data['visitedMentionIds'];
    return TeamChatReadState(
      lastReadMessageId: (data['lastReadMessageId'] ?? '').toString(),
      visitedMentionIds: visited is List
          ? visited.map((item) => item.toString()).toSet()
          : <String>{},
    );
  }

  Future<void> save({
    required String uid,
    required String workspaceId,
    required String teamId,
    required String lastReadMessageId,
    required Set<String> visitedMentionIds,
  }) {
    return withWriteTimeout(
      () => _doc(uid: uid, workspaceId: workspaceId, teamId: teamId).set({
        'lastReadMessageId': lastReadMessageId,
        'visitedMentionIds': visitedMentionIds.toList()..sort(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)),
    );
  }
}
