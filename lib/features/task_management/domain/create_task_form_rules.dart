import 'package:dev_hub/core/utils/calendar_date.dart';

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

  /// True when [due] is strictly before the local calendar day of [reference].
  static bool isDueDateBeforeToday(DateTime due, [DateTime? reference]) {
    return CalendarDate.isBeforeDay(due, reference ?? DateTime.now());
  }
}
