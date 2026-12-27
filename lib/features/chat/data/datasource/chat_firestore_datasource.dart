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

/// True when a server doc already holds this sender's message (e.g. an
/// offline write that synced). Retry must not [set] again — that becomes an
/// UPDATE, and rules only allow admins to update Messages.
bool chatMessageAlreadyPersistedBySender({
  required bool exists,
  required Map<String, dynamic>? data,
  required String senderId,
}) {
  if (!exists || data == null) return false;
  return (data['senderId'] ?? '').toString() == senderId;
}

/// Create-or-reuse send used by [ChatFirestoreDatasourceImpl.sendTextMessage].
///
/// [readServerDoc] should use `Source.server`. When the doc exists with the
/// same sender, skips [create] so retries do not hit update-only rules.
Future<MessageModel> sendChatMessageCreateOrReuse({
  required MessageModel message,
  required Future<({bool exists, Map<String, dynamic>? data})> Function()
      readServerDoc,
  required Future<void> Function(MessageModel message) create,
}) async {
  try {
    final existing = await readServerDoc();
    if (chatMessageAlreadyPersistedBySender(
      exists: existing.exists,
      data: existing.data,
      senderId: message.senderId,
    )) {
      return message;
    }
  } catch (_) {
    // Server get failed (offline / unavailable) — fall through to create.
  }
  await create(message);
  return message;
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

    return withWriteTimeout(
      () => sendChatMessageCreateOrReuse(
        message: message,
        readServerDoc: () async {
          final snap = await ref.get(const GetOptions(source: Source.server));
          return (exists: snap.exists, data: snap.data());
        },
        create: (m) => ref.set(m.toFirestore()),
      ),
    );
  }
}
