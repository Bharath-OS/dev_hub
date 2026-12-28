import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

class ChatDateChip extends StatelessWidget {
  final String dateText;

  const ChatDateChip({
    super.key,
    required this.dateText,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.softSurfaceOf(context),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          dateText,
          style: AppTextStyles.caption.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.mutedOf(context),
            letterSpacing: 0.1,
          ),
        ),
      ),
    );
  }
}
