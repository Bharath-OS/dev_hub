import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/calendar_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CalendarDate', () {
    test('formatDateOnly strips time to yyyy-MM-dd', () {
      expect(
        CalendarDate.formatDateOnly(DateTime(2026, 12, 27, 15, 30)),
        '2026-12-27',
      );
    });

    test('tryParse treats date-only strings as local calendar days', () {
      final parsed = CalendarDate.tryParse('2026-12-27');
      expect(parsed, isNotNull);
      expect(parsed!.isUtc, isFalse);
      expect(parsed.year, 2026);
      expect(parsed.month, 12);
      expect(parsed.day, 27);
      expect(parsed.hour, 0);
    });

    test('tryParse normalizes UTC midnight to local calendar day', () {
      final utc = DateTime.utc(2026, 12, 27);
      final parsed = CalendarDate.tryParse(utc);
      expect(parsed, isNotNull);
      final local = utc.toLocal();
      expect(parsed!.year, local.year);
      expect(parsed.month, local.month);
      expect(parsed.day, local.day);
    });

    test(
      'isBeforeDay is true for yesterday vs today at midnight IST offset',
      () {
        // Simulate "viewed Dec 28 ~01:15 IST" with due Dec 27.
        final nowIstLike = DateTime(2026, 12, 28, 1, 15);
        final due = DateTime(2026, 12, 27);
        expect(CalendarDate.isBeforeDay(due, nowIstLike), isTrue);
      },
    );

    test('isBeforeDay is false when due is today', () {
      final now = DateTime(2026, 12, 27, 23, 59);
      final due = DateTime(2026, 12, 27);
      expect(CalendarDate.isBeforeDay(due, now), isFalse);
    });

    test('UTC-stored local midnight yesterday is before today', () {
      final today = DateTime(2026, 12, 28, 1, 15);
      final yesterdayLocal = DateTime(2026, 12, 27);
      // Common storage: local calendar day encoded as UTC y/m/d midnight.
      final asUtc = DateTime.utc(
        yesterdayLocal.year,
        yesterdayLocal.month,
        yesterdayLocal.day,
      );
      expect(CalendarDate.isBeforeDay(asUtc, today), isTrue);
    });

    test('tryParse returns null for empty / garbage', () {
      expect(CalendarDate.tryParse(null), isNull);
      expect(CalendarDate.tryParse(''), isNull);
      expect(CalendarDate.tryParse('not-a-date'), isNull);
    });

    test('tryParseDateTime keeps clock time from ISO strings', () {
      final parsed = CalendarDate.tryParseDateTime('2026-12-27T15:30:00.000');
      expect(parsed, isNotNull);
      expect(parsed!.hour, 15);
      expect(parsed.minute, 30);
    });

    test('tryParse strips time for overdue calendar-day comparisons', () {
      final parsed = CalendarDate.tryParse('2026-12-27T15:30:00.000');
      expect(parsed, isNotNull);
      expect(parsed!.hour, 0);
      expect(parsed.minute, 0);
    });

    test(
      'Timestamp uses real type check and keeps time for tryParseDateTime',
      () {
        final ts = Timestamp.fromDate(DateTime(2026, 12, 27, 15, 45));
        final withTime = CalendarDate.tryParseDateTime(ts);
        expect(withTime, isNotNull);
        expect(withTime!.hour, 15);
        expect(withTime.minute, 45);
        final day = CalendarDate.tryParse(ts);
        expect(day!.hour, 0);
        expect(day.day, 27);
      },
    );
  });
}
