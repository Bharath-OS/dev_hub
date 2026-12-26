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
    // Midday UTC stays on distinct local calendar days in every common offset
    // (including Asia/Kolkata); avoid near-midnight UTC pairs that can collapse
    // onto the same local day east of UTC.
    final a = DateTime.utc(2026, 1, 2, 12);
    final b = DateTime.utc(2026, 1, 3, 12);
    expect(chatIsSameCalendarDay(a, b), isFalse);
    expect(chatIsSameCalendarDay(a, a.toLocal()), isTrue);
  });
}
