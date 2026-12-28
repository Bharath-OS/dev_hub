import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/params/firestore_params.dart';
import '../database_interface.dart';
import 'snapshot_one_shot.dart';

class FirestoreService implements DatabaseInterface<FirestoreParams, dynamic> {
  late final FirebaseFirestore _firestore;

  FirestoreService(FirebaseFirestore firestore) : _firestore = firestore;

  /// Creates a workspace doc and increments the owner's `workspacesCreatedCount`.
  Future<void> createWorkspaceWithCreatedCount({
    required String workspaceCollectionPath,
    required String workspaceId,
    required Map<String, dynamic> workspaceData,
    required String ownerFirebaseUid,
  }) async {
    final batch = _firestore.batch();
    batch.set(
      _firestore.collection(workspaceCollectionPath).doc(workspaceId),
      workspaceData,
    );
    batch.set(_firestore.collection('Users').doc(ownerFirebaseUid), {
      'workspacesCreatedCount': FieldValue.increment(1),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  @override
  Future<void> create(FirestoreParams params) async {
    try {
      if (params.id == null) {
        await _firestore.collection(params.collectionPath).add(params.data!);
        return;
      }
      await _firestore
          .collection(params.collectionPath)
          .doc(params.id)
          .set(params.data!, params.merge ? SetOptions(merge: true) : null);
    } catch (error) {
      // Must rethrow — a swallowed permission/path error looks like success
      // to callers (e.g. GitHub issue created but Firestore never written).
      throw Failure(error.toString());
    }
  }

  @override
  Future<void> update(FirestoreParams params) async {
    await _firestore
        .collection(params.collectionPath)
        .doc(params.id)
        .update(params.data!);
  }

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> read(
    FirestoreParams params,
  ) async {
    return await _firestore
        .collection(params.collectionPath)
        .doc(params.id)
        .get();
  }

  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> readAll(FirestoreParams params) {
    Query<Map<String, dynamic>> query = _firestore.collection(
      params.collectionPath,
    );

    if (params.arrayContainsField != null &&
        params.arrayContainsValue != null) {
      query = query.where(
        params.arrayContainsField!,
        arrayContains: params.arrayContainsValue,
      );
    } else if (params.queryField != null && params.queryValue != null) {
      query = query.where(params.queryField!, isEqualTo: params.queryValue);
    }

    final orderByField = params.orderByField;
    if (orderByField != null && orderByField.isNotEmpty) {
      query = query.orderBy(orderByField, descending: true);
    }

    return streamWithOneShotFallback(
      snapshots: query.snapshots(),
      loadOnce: () => query.get(),
    );
  }

  /// Atomically adds [value] to an array field on a document using
  /// `arrayUnion`. If the document does not exist it is created.
  Future<void> addToArray(
    FirestoreParams params, {
    required String array,
    required dynamic value,
  }) async {
    await _firestore
        .collection(params.collectionPath)
        .doc(params.id)
        .set({
          array: FieldValue.arrayUnion([value]),
        }, SetOptions(merge: true))
        .onError((error, _) => throw Exception(error.toString()));
  }

  /// Atomically removes [value] from an array field using `arrayRemove`.
  Future<void> removeFromArray(
    FirestoreParams params, {
    required String array,
    required dynamic value,
  }) async {
    await _firestore
        .collection(params.collectionPath)
        .doc(params.id)
        .set({
          array: FieldValue.arrayRemove([value]),
        }, SetOptions(merge: true))
        .onError((error, _) => throw Exception(error.toString()));
  }

  @override
  Future<void> delete(FirestoreParams params) async {
    await _firestore.collection(params.collectionPath).doc(params.id).delete();
  }

  /// Deletes every document in [collectionPath] in batches of ≤500.
  /// Does not recurse into subcollections.
  Future<int> deleteCollection(String collectionPath) async {
    const pageSize = 400;
    var deleted = 0;
    while (true) {
      final snapshot = await _firestore
          .collection(collectionPath)
          .limit(pageSize)
          .get();
      if (snapshot.docs.isEmpty) break;

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      deleted += snapshot.docs.length;
      if (snapshot.docs.length < pageSize) break;
    }
    return deleted;
  }

  /// Deletes every document in [collectionPath], first deleting each listed
  /// nested subcollection under every document (e.g. Tasks → Activities).
  Future<int> deleteCollectionDeep({
    required String collectionPath,
    List<String> nestedSubcollections = const [],
  }) async {
    var deleted = 0;
    const pageSize = 200;
    while (true) {
      final snapshot = await _firestore
          .collection(collectionPath)
          .limit(pageSize)
          .get();
      if (snapshot.docs.isEmpty) break;

      for (final doc in snapshot.docs) {
        for (final nested in nestedSubcollections) {
          deleted += await deleteCollection('${doc.reference.path}/$nested');
        }
        await doc.reference.delete();
        deleted += 1;
      }
      if (snapshot.docs.length < pageSize) break;
    }
    return deleted;
  }

  /// Deletes every document in the collection group named [collection] whose
  /// [field] equals [value], across all parent documents.
  ///
  /// When the document's parent lives in [parentCollection] (e.g. the
  /// `Members` sub-collection of `Workspaces`), the deleted document's id is
  /// also removed from that parent's [parentArrayField] array to keep the
  /// workspace index in sync. Returns the number of documents deleted.
  Future<int> deleteWhereInCollectionGroup({
    required String collection,
    required String field,
    required dynamic value,
    String parentCollection = 'Workspaces',
    String parentArrayField = 'memberUids',
  }) async {
    final snapshot = await _firestore
        .collectionGroup(collection)
        .where(field, isEqualTo: value)
        .get();

    if (snapshot.docs.isEmpty) return 0;

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);

      final parent = doc.reference.parent.parent;
      if (parent != null && parent.parent.id == parentCollection) {
        batch.set(parent, {
          parentArrayField: FieldValue.arrayRemove([doc.id]),
        }, SetOptions(merge: true));
      }
    }
    await batch.commit();
    return snapshot.docs.length;
  }
}
