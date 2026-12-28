import 'package:cloud_firestore/cloud_firestore.dart';

/// Calendar-day helpers for due dates (timezone-safe comparisons).
///
/// Due dates are treated as **dates**, not timestamps, when comparing overdue.
/// Stored values may be date-only (`yyyy-MM-dd`), ISO-8601, or Firestore
/// Timestamps — parsing accepts all; writers keep the historical ISO format.
class CalendarDate {
  CalendarDate._();

  /// Local calendar day for [value] (time stripped after [DateTime.toLocal]).
  static DateTime dayOf(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  /// True when [due] is strictly before the local calendar day of [reference].
  static bool isBeforeDay(DateTime due, DateTime reference) {
    return dayOf(due).isBefore(dayOf(reference));
  }

  /// Formats a calendar day as `yyyy-MM-dd` (display / comparison helpers).
  static String formatDateOnly(DateTime value) {
    final day = dayOf(value);
    final y = day.year.toString().padLeft(4, '0');
    final m = day.month.toString().padLeft(2, '0');
    final d = day.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses stored due dates into a local calendar [DateTime] at midnight.
  ///
  /// Date-only strings are interpreted as **local** calendar days (unlike
  /// [DateTime.parse], which treats `yyyy-MM-dd` as UTC).
  static DateTime? tryParse(dynamic value) {
    final instant = tryParseDateTime(value);
    return instant == null ? null : dayOf(instant);
  }

  /// Parses timestamps / ISO strings **keeping clock time** (for PR updatedAt).
  static DateTime? tryParseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.toLocal();
    if (value is Timestamp) return value.toDate().toLocal();

    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true).toLocal();
    }

    final raw = value.toString().trim();
    if (raw.isEmpty) return null;

    final dateOnly = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(raw);
    if (dateOnly != null) {
      return DateTime(
        int.parse(dateOnly.group(1)!),
        int.parse(dateOnly.group(2)!),
        int.parse(dateOnly.group(3)!),
      );
    }

    final parsed = DateTime.tryParse(raw);
    return parsed?.toLocal();
  }
}
