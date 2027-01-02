import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';
import 'package:dev_hub/features/chat/data/models/message_model.dart';

/// Short bound for the retry-only server existence check.
const kChatRetryServerCheckTimeout = Duration(seconds: 3);

/// Firestore persistence under
/// `Workspaces/{workspaceId}/Teams/{teamId}/Messages`.
abstract interface class ChatFirestoreDatasource {
  Stream<List<MessageModel>> watchMessages({
    required String workspaceId,
    required String teamId,
    bool announcement = false,
  });

  /// Persists [message]. First sends write immediately (offline-queued).
  /// Retries ([isRetry]) check the server doc first so a synced offline write
  /// is not rewritten as an UPDATE (member rules are create-only).
  Future<MessageModel> sendTextMessage(
    MessageModel message, {
    bool isRetry = false,
    bool announcement = false,
  });

  String generateId({
    required String workspaceId,
    required String teamId,
    bool announcement = false,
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

/// True when a retry server-check failed because of network / unavailable /
/// timeout — not permission or other hard failures.
bool isChatRetryOfflineCheckError(Object error) {
  if (error is OfflineSyncFailure) return true;
  if (error is TimeoutException) return true;
  if (error is FirebaseException) {
    switch (error.code) {
      case 'unavailable':
      case 'deadline-exceeded':
      case 'network-request-failed':
        return true;
      default:
        return false;
    }
  }
  final lower = error.toString().toLowerCase();
  return lower.contains('unavailable') ||
      lower.contains('timeout') ||
      lower.contains('timed out') ||
      lower.contains('socketexception') ||
      lower.contains('network-request-failed') ||
      lower.contains('failed host lookup') ||
      lower.contains('connection refused') ||
      (lower.contains('network') && !lower.contains('permission'));
}

/// Maps a non-offline retry-check error to a typed [Failure] (never raw text).
Failure failureFromChatRetryCheck(Object error) {
  if (error is Failure) return error;
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
      case 'unauthenticated':
        return PermissionFailure();
      case 'not-found':
        return NotFoundFailure();
      default:
        break;
    }
  }
  return ServerFailure();
}

/// Retry-only create-or-reuse. When the server check cannot complete (offline /
/// timeout), throws [OfflineSyncFailure] and does **not** write — keeps the
/// message pending instead of queuing an illegal UPDATE. Permission and other
/// hard failures throw typed [Failure]s (not offline copy).
Future<MessageModel> retryChatMessageCreateOrReuse({
  required MessageModel message,
  required Future<({bool exists, Map<String, dynamic>? data})> Function()
      readServerDoc,
  required Future<void> Function(MessageModel message) create,
}) async {
  late final ({bool exists, Map<String, dynamic>? data}) existing;
  try {
    existing = await readServerDoc();
  } catch (error) {
    if (isChatRetryOfflineCheckError(error)) {
      throw OfflineSyncFailure();
    }
    throw failureFromChatRetryCheck(error);
  }
  if (chatMessageAlreadyPersistedBySender(
    exists: existing.exists,
    data: existing.data,
    senderId: message.senderId,
  )) {
    return message;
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
    bool announcement = false,
  }) {
    final workspace = _firestore.collection('Workspaces').doc(workspaceId);
    if (announcement) {
      return workspace.collection('AnnouncementMessages');
    }
    return workspace.collection('Teams').doc(teamId).collection('Messages');
  }

  @override
  String generateId({
    required String workspaceId,
    required String teamId,
    bool announcement = false,
  }) {
    return _collection(
      workspaceId: workspaceId,
      teamId: teamId,
      announcement: announcement,
    ).doc().id;
  }

  @override
  Stream<List<MessageModel>> watchMessages({
    required String workspaceId,
    required String teamId,
    bool announcement = false,
  }) {
    // Do not orderBy createdAt. A pending server timestamp is null, and
    // orderBy drops those documents until the write is acknowledged.
    // Announcement reads are the full collection: join time is not a filter.
    return _collection(
      workspaceId: workspaceId,
      teamId: teamId,
      announcement: announcement,
    )
        .snapshots()
        .map((snapshot) {
          final rows = snapshot.docs
              .map(
                (doc) => (
                  message: MessageModel.fromFirestore(
                    id: doc.id,
                    data: doc.data(),
                  ),
                  pending: doc.data()['createdAt'] == null,
                ),
              )
              .toList();
          rows.sort((a, b) {
            if (a.pending != b.pending) return a.pending ? 1 : -1;
            final byTime = a.message.createdAt.compareTo(b.message.createdAt);
            if (byTime != 0) return byTime;
            return a.message.id.compareTo(b.message.id);
          });
          return rows.map((row) => row.message).toList();
        });
  }

  @override
  Future<MessageModel> sendTextMessage(
    MessageModel message, {
    bool isRetry = false,
    bool announcement = false,
  }) async {
    final ref = _collection(
      workspaceId: message.workspaceId,
      teamId: message.teamId,
      announcement: announcement,
    ).doc(message.id);

    if (!isRetry) {
      // First send: write immediately so offline clients queue the create.
      await withWriteTimeout(() => ref.set(message.toFirestore()));
      return message;
    }

    return withWriteTimeout(
      () => retryChatMessageCreateOrReuse(
        message: message,
        readServerDoc: () async {
          final snap = await ref
              .get(const GetOptions(source: Source.server))
              .timeout(kChatRetryServerCheckTimeout);
          return (exists: snap.exists, data: snap.data());
        },
        create: (m) => ref.set(m.toFirestore()),
      ),
    );
  }
}
