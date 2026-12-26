import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';

class WorkspaceDetailAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  const WorkspaceDetailAppBar({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.cardOf(context),
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: AppColors.headingOf(context)),
        onPressed: () => context.pop(),
      ),
      title: Text(
        title,
        style: AppTextStyles.title.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.headingOf(context),
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.more_vert, color: AppColors.headingOf(context)),
          onPressed: () {},
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
