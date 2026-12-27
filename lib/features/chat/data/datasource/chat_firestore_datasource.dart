import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';
import 'package:dev_hub/features/chat/data/models/message_model.dart';

/// Firestore persistence under
/// `Workspaces/{workspaceId}/Teams/{teamId}/Messages`.
abstract interface class ChatFirestoreDatasource {
  Stream<List<MessageModel>> watchMessages({
    required String workspaceId,
    required String teamId,
  });

  Future<MessageModel> sendTextMessage(MessageModel message);

  String generateId({
    required String workspaceId,
    required String teamId,
  });
}

class ChatFirestoreDatasourceImpl implements ChatFirestoreDatasource {
  final FirebaseFirestore _firestore;

  ChatFirestoreDatasourceImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection({
    required String workspaceId,
    required String teamId,
  }) {
    return _firestore
        .collection('Workspaces')
        .doc(workspaceId)
        .collection('Teams')
        .doc(teamId)
        .collection('Messages');
  }

  @override
  String generateId({
    required String workspaceId,
    required String teamId,
  }) {
    return _collection(workspaceId: workspaceId, teamId: teamId).doc().id;
  }

  @override
  Stream<List<MessageModel>> watchMessages({
    required String workspaceId,
    required String teamId,
  }) {
    return _collection(workspaceId: workspaceId, teamId: teamId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => MessageModel.fromFirestore(
                  id: doc.id,
                  data: doc.data(),
                ),
              )
              .toList(),
        );
  }

  @override
  Future<MessageModel> sendTextMessage(MessageModel message) async {
    final ref = _collection(
      workspaceId: message.workspaceId,
      teamId: message.teamId,
    ).doc(message.id);

    await withWriteTimeout(() => ref.set(message.toFirestore()));

    // Prefer client clock for immediate UI; stream will reconcile.
    return message;
  }
}
