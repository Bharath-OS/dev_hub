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

  FirestoreParams({
    required this.collectionPath,
    this.id,
    this.data,
    this.queryField,
    this.queryValue,
    this.arrayContainsField,
    this.arrayContainsValue,
    this.orderByField = 'Created At',
  });
}