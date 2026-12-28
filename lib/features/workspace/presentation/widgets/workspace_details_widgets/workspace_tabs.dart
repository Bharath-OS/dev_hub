import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

class WorkspaceTabs extends StatelessWidget implements PreferredSizeWidget {
  final TabController controller;

  static const List<String> tabs = ['Overview', 'Teams', 'Tasks', 'Activity'];

  const WorkspaceTabs({
    super.key,
    required this.controller,
  });

  @override
  Size get preferredSize => const Size.fromHeight(48);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardOf(context),
      child: TabBar(
        controller: controller,
        indicatorColor: AppColors.accentOf(context),
        indicatorWeight: 3,
        labelColor: AppColors.accentOf(context),
        unselectedLabelColor: AppColors.mutedOf(context),
        labelStyle: AppTextStyles.bodyMedium.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: AppTextStyles.bodyMedium.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        tabs: [
          for (final label in tabs)
            Tab(
              child: Semantics(
                button: true,
                label: '$label tab',
                child: Text(label),
              ),
            ),
        ],
      ),
    );
  }
}
