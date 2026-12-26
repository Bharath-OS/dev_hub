/// Pure validation for create/edit task bottom sheet fields.
class CreateTaskFormRules {
  CreateTaskFormRules._();

  static String? titleValidationMessage(String rawTitle) {
    if (rawTitle.trim().isEmpty) {
      return 'Enter a task title';
    }
    return null;
  }

  static String? assigneesValidationMessage(int assigneeCount) {
    if (assigneeCount <= 0) {
      return 'Select at least one assignee';
    }
    return null;
  }

  /// True when [due] is strictly before the calendar day of [reference].
  static bool isDueDateBeforeToday(DateTime due, [DateTime? reference]) {
    final ref = reference ?? DateTime.now();
    final dueDay = DateTime(due.year, due.month, due.day);
    final today = DateTime(ref.year, ref.month, ref.day);
    return dueDay.isBefore(today);
  }
}
