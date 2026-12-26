import 'package:dev_hub/features/task_management/domain/create_task_form_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CreateTaskFormRules', () {
    test('title requires non-empty trimmed text', () {
      expect(CreateTaskFormRules.titleValidationMessage(''), isNotNull);
      expect(CreateTaskFormRules.titleValidationMessage('   '), isNotNull);
      expect(
        CreateTaskFormRules.titleValidationMessage('  Ship fix  '),
        isNull,
      );
    });

    test('assignees require at least one member', () {
      expect(CreateTaskFormRules.assigneesValidationMessage(0), isNotNull);
      expect(CreateTaskFormRules.assigneesValidationMessage(1), isNull);
    });

    test('flags calendar days before today as past due', () {
      final today = DateTime(2026, 6, 15, 14, 30);
      expect(
        CreateTaskFormRules.isDueDateBeforeToday(DateTime(2026, 6, 14), today),
        isTrue,
      );
      expect(
        CreateTaskFormRules.isDueDateBeforeToday(
          DateTime(2026, 6, 15, 9, 0),
          today,
        ),
        isFalse,
      );
      expect(
        CreateTaskFormRules.isDueDateBeforeToday(DateTime(2026, 6, 16), today),
        isFalse,
      );
    });
  });
}
