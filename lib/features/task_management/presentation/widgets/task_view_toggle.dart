import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

/// Labeled List / Kanban switch for task screens.
class TaskViewToggle extends StatelessWidget {
  final bool board;
  final ValueChanged<bool> onChanged;

  const TaskViewToggle({
    super.key,
    required this.board,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Task view',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToggleChip(
            key: const Key('task-view-list'),
            label: 'List',
            icon: Icons.view_list_rounded,
            selected: !board,
            onTap: () => onChanged(false),
          ),
          const SizedBox(width: 8),
          _ToggleChip(
            key: const Key('task-view-kanban'),
            label: 'Kanban',
            icon: Icons.view_kanban_rounded,
            selected: board,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleChip({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryFixedOf(context) : AppColors.cardOf(context),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? AppColors.accentOf(context)
                    : AppColors.mutedOf(context),
              ),
              SizedBox(width: 6),
              Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  color: selected
                      ? AppColors.accentOf(context)
                      : AppColors.mutedOf(context),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
