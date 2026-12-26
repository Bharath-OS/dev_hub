import 'package:dev_hub/features/chat/presentation/utils/chat_date_labels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chatDateChipLabel prints Today for same calendar day', () {
    expect(chatDateChipLabel(DateTime.now()), 'Today');
  });

  test('chatDateChipLabel prints Yesterday', () {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    expect(chatDateChipLabel(yesterday), 'Yesterday');
  });

  test('chatIsSameCalendarDay compares local days', () {
    // Construct local calendar days so the assertion is timezone-independent.
    // (UTC instants near midnight can land on the same local day in e.g. IST.)
    final localA = DateTime(2026, 1, 2, 10);
    final localB = DateTime(2026, 1, 3, 10);
    expect(chatIsSameCalendarDay(localA, localB), isFalse);
    expect(chatIsSameCalendarDay(localA, DateTime(2026, 1, 2, 22)), isTrue);

    // Midday UTC stays on distinct local calendar days in every common offset
    // (including Asia/Kolkata); avoid near-midnight UTC pairs that can collapse
    // onto the same local day east of UTC.
    final utcA = DateTime.utc(2026, 1, 2, 12);
    final utcB = DateTime.utc(2026, 1, 3, 12);
    expect(chatIsSameCalendarDay(utcA, utcB), isFalse);
    expect(chatIsSameCalendarDay(utcA, utcA.toLocal()), isTrue);
  });
}
