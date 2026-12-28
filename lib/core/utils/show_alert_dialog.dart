import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

Future<bool?> showAlertDialog({
  required BuildContext context,
  required String title,
  required String description,
}) async {
  return await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      backgroundColor: AppColors.cardOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      title: Text(
        title,
        style: AppTextStyles.title.copyWith(color: AppColors.headingOf(context)),
      ),
      content: Text(
        description,
        style: AppTextStyles.body.copyWith(color: AppColors.mutedOf(context)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            'No',
            style: AppTextStyles.button.copyWith(color: AppColors.mutedOf(context)),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            'Yes',
            style: AppTextStyles.button.copyWith(color: AppColors.accentOf(context)),
          ),
        ),
      ],
    ),
  );
}
