import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';

class WorkspaceSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;

  const WorkspaceSearchBar({super.key, this.controller, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: AppTextStyles.body.copyWith(
        color: AppColors.headingOf(context),
        fontSize: 15,
      ),
      decoration: InputDecoration(
        hintText: 'Search workspaces...',
        hintStyle: AppTextStyles.body.copyWith(
          color: AppColors.mutedOf(context),
          fontSize: 15,
        ),
        prefixIcon: Icon(Icons.search, color: AppColors.mutedOf(context)),
        filled: true,
        fillColor: AppColors.cardOf(context),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdBorderRadius,
          borderSide: BorderSide(color: AppColors.borderOf(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdBorderRadius,
          borderSide: BorderSide(color: AppColors.accentOf(context)),
        ),
      ),
    );
  }
}
