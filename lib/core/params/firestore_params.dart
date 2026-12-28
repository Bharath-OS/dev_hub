class FirestoreParams {
  final String collectionPath;
  final String? id;
  final Map<String, dynamic>? data;
  final String? queryField;
  final dynamic queryValue;
  final String? arrayContainsField;
  final dynamic arrayContainsValue;
  /// When null, [FirestoreService.readAll] skips orderBy (avoids composite
  /// indexes for simple array-contains queries). Defaults to workspace field.
  final String? orderByField;

  /// When true, [FirestoreService.create] merges into an existing document
  /// instead of replacing it. Used for `Users/{uid}` so login cannot drop
  /// server-owned fields such as `subscription` and `workspacesCreatedCount`.
  final bool merge;

  FirestoreParams({
    required this.collectionPath,
    this.id,
    this.data,
    this.queryField,
    this.queryValue,
    this.arrayContainsField,
    this.arrayContainsValue,
    this.orderByField = 'Created At',
    this.merge = false,
  });
}