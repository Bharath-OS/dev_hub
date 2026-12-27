import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_priority_styles.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('TaskPriorityStyles', () {
    test('maps every priority to semantic AppColors tokens', () {
      for (final priority in TaskPriority.values) {
        final style = TaskPriorityStyles.resolve(priority);
        expect(style.accent, isA<Color>());
        expect(style.background, isA<Color>());
        expect(style.label, isNotEmpty);
      }

      final critical = TaskPriorityStyles.resolve(TaskPriority.critical);
      expect(critical.accent, AppColors.onErrorContainer);
      expect(critical.background, AppColors.errorContainer);

      final low = TaskPriorityStyles.resolve(TaskPriority.low);
      expect(low.accent, AppColors.onSurfaceVariant);
      expect(low.background, AppColors.quickActionGray);
    });

    test('dark resolve uses dark chip containers', () {
      final critical = TaskPriorityStyles.resolveForBrightness(
        TaskPriority.critical,
        Brightness.dark,
      );
      expect(critical.accent, AppColors.darkError);
      expect(critical.background, AppColors.darkCriticalContainer);

      final low = TaskPriorityStyles.resolveForBrightness(
        TaskPriority.low,
        Brightness.dark,
      );
      expect(low.accent, AppColors.darkOnSurfaceVariant);
      expect(low.background, AppColors.darkNeutralContainer);
    });
  });
}
