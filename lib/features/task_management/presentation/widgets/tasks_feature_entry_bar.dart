import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

/// App-bar action that opens workspace milestones with a clear label.
class TasksFeatureEntryBar extends StatelessWidget {
  final VoidCallback onMilestonesTap;

  const TasksFeatureEntryBar({super.key, required this.onMilestonesTap});

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      key: const Key('entry-milestones'),
      onPressed: onMilestonesTap,
      icon: const Icon(Icons.flag_outlined, size: 18, color: AppColors.primary),
      label: Text(
        'Milestones',
        style: AppTextStyles.caption.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
