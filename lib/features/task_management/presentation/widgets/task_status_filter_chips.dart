import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter.dart';
import 'package:material_ui/material_ui.dart';

class TaskStatusFilterChips extends StatelessWidget {
  final TaskListFilter selected;
  final List<TasksEntity> tasks;
  final ValueChanged<TaskListFilter> onSelected;

  const TaskStatusFilterChips({
    super.key,
    required this.selected,
    required this.tasks,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: TaskListFilter.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final filter = TaskListFilter.values[index];
          final isSelected = selected == filter;
          final count = countForFilter(tasks, filter);
          return GestureDetector(
            onTap: () => onSelected(filter),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryContainer
                    : AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryContainer
                      : AppColors.border,
                ),
              ),
              child: Text(
                '${filter.label} · $count',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? AppColors.onPrimary
                      : AppColors.headingOf(context),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
