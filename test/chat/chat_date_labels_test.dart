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
    final a = DateTime(2026, 1, 2, 10);
    final b = DateTime(2026, 1, 3, 10);
    expect(chatIsSameCalendarDay(a, b), isFalse);
    expect(chatIsSameCalendarDay(a, DateTime(2026, 1, 2, 22)), isTrue);
  });
}
