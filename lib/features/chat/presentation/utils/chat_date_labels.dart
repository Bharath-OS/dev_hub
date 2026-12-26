import 'package:intl/intl.dart';

String chatDateChipLabel(DateTime createdAt) {
  final local = createdAt.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final messageDay = DateTime(local.year, local.month, local.day);
  final delta = today.difference(messageDay).inDays;
  if (delta == 0) return 'Today';
  if (delta == 1) return 'Yesterday';
  return DateFormat('MMM d, yyyy').format(local);
}

bool chatIsSameCalendarDay(DateTime a, DateTime b) {
  final al = a.toLocal();
  final bl = b.toLocal();
  return al.year == bl.year && al.month == bl.month && al.day == bl.day;
}