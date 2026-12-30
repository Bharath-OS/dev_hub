import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:material_ui/material_ui.dart';

class TaskPriorityStyle {
  final String label;
  final Color accent;
  final Color background;

  const TaskPriorityStyle({
    required this.label,
    required this.accent,
    required this.background,
  });
}

/// Semantic priority colors from [AppColors] (no raw hex in feature UI).
class TaskPriorityStyles {
  TaskPriorityStyles._();

  /// Light-theme resolve kept for callers that don't have a [BuildContext].
  /// Prefer [of] in widgets so dark mode gets readable chip fills.
  static TaskPriorityStyle resolve(TaskPriority priority) {
    return resolveForBrightness(priority, Brightness.light);
  }

  static TaskPriorityStyle of(BuildContext context, TaskPriority priority) {
    return resolveForBrightness(priority, Theme.of(context).brightness);
  }

  static TaskPriorityStyle resolveForBrightness(
    TaskPriority priority,
    Brightness brightness,
  ) {
    final dark = brightness == Brightness.dark;
    return switch (priority) {
      TaskPriority.critical => TaskPriorityStyle(
        label: 'Critical',
        // on*Container accents meet WCAG AA on their soft fills.
        accent: dark ? AppColors.darkError : AppColors.onErrorContainer,
        background: dark
            ? AppColors.darkCriticalContainer
            : AppColors.errorContainer,
      ),
      TaskPriority.high => TaskPriorityStyle(
        label: 'High',
        accent: dark ? AppColors.darkWarning : AppColors.taskHigh,
        background: dark
            ? AppColors.darkWarningContainer
            : AppColors.taskHighContainer,
      ),
      TaskPriority.medium => TaskPriorityStyle(
        label: 'Medium',
        accent: dark ? AppColors.darkPrimary : AppColors.taskMedium,
        background: dark
            ? AppColors.darkPillBackground
            : AppColors.taskMediumContainer,
      ),
      TaskPriority.low => TaskPriorityStyle(
        label: 'Low',
        accent: dark ? AppColors.darkSuccess : AppColors.taskLow,
        background: dark
            ? AppColors.darkSuccessContainer
            : AppColors.taskLowContainer,
      ),
    };
  }

  /// Brighter color for the decorative bar on the left of a task card.
  static Color barColor(TaskPriority priority) {
    return switch (priority) {
      TaskPriority.critical => AppColors.error,
      TaskPriority.high => AppColors.taskHighBar,
      TaskPriority.medium => AppColors.taskMediumBar,
      TaskPriority.low => AppColors.taskLowBar,
    };
  }

  static IconData iconFor(TaskPriority priority) {
    return switch (priority) {
      TaskPriority.critical => Icons.change_history_rounded,
      TaskPriority.high => Icons.circle,
      TaskPriority.medium => Icons.circle,
      TaskPriority.low => Icons.circle,
    };
  }
}
