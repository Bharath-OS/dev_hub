import 'package:dev_hub/features/notifications/presentation/widgets/main_shell_notifications_host.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onMenuPressed;
  final VoidCallback? onSearchPressed;
  final List<Widget>? actions;

  const CustomAppBar({
    super.key,
    this.onMenuPressed,
    this.onSearchPressed,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.cardOf(context),
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Text(
        'DevHub',
        style: AppTextStyles.title.copyWith(
          color: AppColors.accentOf(context),
          fontWeight: FontWeight.bold,
          fontSize: 22,
        ),
      ),
      centerTitle: true,
      actions:
          actions ?? const [MainShellNotificationsHost(), SizedBox(width: 4)],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
