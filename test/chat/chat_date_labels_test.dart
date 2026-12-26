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
    final a = DateTime.utc(2026, 1, 2, 23);
    final b = DateTime.utc(2026, 1, 3, 1);
    expect(chatIsSameCalendarDay(a, b), isFalse);
  });
}