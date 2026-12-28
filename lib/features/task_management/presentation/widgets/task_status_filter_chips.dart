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
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        // Clip so chips cannot paint past the viewport after horizontal scroll
        // (looked "magnified/cut off" on phone Overview → Tasks/Kanban).
        clipBehavior: Clip.hardEdge,
        child: Row(
          children: [
            for (
              var index = 0;
              index < TaskListFilter.values.length;
              index++
            ) ...[
              if (index > 0) const SizedBox(width: AppSpacing.sm),
              _FilterChipButton(
                filter: TaskListFilter.values[index],
                selected: selected,
                tasks: tasks,
                onSelected: onSelected,
              ),
            ],
            const SizedBox(width: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.filter,
    required this.selected,
    required this.tasks,
    required this.onSelected,
  });

  final TaskListFilter filter;
  final TaskListFilter selected;
  final List<TasksEntity> tasks;
  final ValueChanged<TaskListFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == filter;
    final count = countForFilter(tasks, filter);
    return GestureDetector(
      onTap: () => onSelected(filter),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryFillOf(context)
              : AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: isSelected ? AppColors.primaryFillOf(context) : AppColors.borderOf(context),
          ),
        ),
        child: Text(
          '${filter.label} · $count',
          style: AppTextStyles.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: isSelected
                ? AppColors.onPrimaryFillOf(context)
                : AppColors.headingOf(context),
          ),
        ),
      ),
    );
  }
}
