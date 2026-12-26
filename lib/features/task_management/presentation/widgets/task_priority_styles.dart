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

  static TaskPriorityStyle resolve(TaskPriority priority) {
    return switch (priority) {
      TaskPriority.critical => const TaskPriorityStyle(
        label: 'Critical',
        accent: AppColors.error,
        background: AppColors.errorContainer,
      ),
      TaskPriority.high => const TaskPriorityStyle(
        label: 'High',
        accent: AppColors.warning,
        background: AppColors.warningContainer,
      ),
      TaskPriority.medium => const TaskPriorityStyle(
        label: 'Medium',
        accent: AppColors.info,
        background: AppColors.infoContainer,
      ),
      TaskPriority.low => const TaskPriorityStyle(
        label: 'Low',
        accent: AppColors.outline,
        background: AppColors.quickActionGray,
      ),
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
