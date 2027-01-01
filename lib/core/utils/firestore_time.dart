import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore write sentinel. Resolves to the server clock, not the device clock.
///
/// Use this for every stored time, including createdAt, updatedAt, and deletedAt.
FieldValue firestoreServerTime() => FieldValue.serverTimestamp();

/// Reads a stored time from a [Timestamp], [DateTime], epoch millis, or ISO string.
///
/// Older documents still store ISO strings. New writes use server timestamps.
DateTime? readFirestoreDateTime(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
  }
  final raw = value.toString().trim();
  if (raw.isEmpty || raw.startsWith('Timestamp(')) return null;
  return DateTime.tryParse(raw);
}

/// ISO-8601 UTC string for models that still keep times as strings.
String readFirestoreTimeIso(dynamic value) {
  return readFirestoreDateTime(value)?.toUtc().toIso8601String() ?? '';
}
