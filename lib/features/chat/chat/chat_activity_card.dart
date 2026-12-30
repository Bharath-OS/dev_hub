import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/presentation/utils/chat_bubble_layout.dart';
import 'package:material_ui/material_ui.dart';

class ChatActivityCardTheme {
  final Color accent;
  final Color headerBackground;
  final Color chipBackground;
  final Color borderColor;
  final IconData icon;

  const ChatActivityCardTheme({
    required this.accent,
    required this.headerBackground,
    required this.chipBackground,
    required this.borderColor,
    required this.icon,
  });
}

/// Shared frame for activity cards in team chat (pull requests and tasks):
/// tinted header with an optional chip, a title, details and a footer.
class ChatActivityCard extends StatelessWidget {
  final ChatActivityCardTheme theme;
  final String headline;
  final String? chipLabel;
  final String title;
  final List<Widget> details;
  final Widget? action;
  final String time;
  final VoidCallback? onTap;
  final Alignment alignment;

  const ChatActivityCard({
    super.key,
    required this.theme,
    required this.headline,
    this.chipLabel,
    required this.title,
    this.details = const [],
    this.action,
    required this.time,
    this.onTap,
    this.alignment = Alignment.centerLeft,
  });

  static ButtonStyle actionStyle(ChatActivityCardTheme theme) {
    return FilledButton.styleFrom(
      backgroundColor: theme.chipBackground,
      foregroundColor: theme.accent,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      visualDensity: VisualDensity.compact,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: ChatBubbleLayout.maxContentWidth(context),
        ),
        child: Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: AppSpacing.md),
          color: AppColors.cardOf(context),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.mdBorderRadius,
            side: BorderSide(color: theme.borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm + 2,
                  ),
                  decoration: BoxDecoration(color: theme.headerBackground),
                  child: Row(
                    children: [
                      Icon(theme.icon, color: theme.accent, size: 20),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          headline,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.headingOf(context),
                          ),
                        ),
                      ),
                      if (chipLabel != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.chipBackground,
                            borderRadius: AppRadius.smBorderRadius,
                          ),
                          child: Text(
                            chipLabel!,
                            style: AppTextStyles.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.accent,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.headingOf(context),
                          height: 1.35,
                        ),
                      ),
                      ...details,
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          ?action,
                          const Spacer(),
                          Text(
                            time,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.mutedOf(context),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon and muted text line used inside [ChatActivityCard].
class ChatActivityDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final int? maxLines;

  const ChatActivityDetailRow({
    super.key,
    required this.icon,
    required this.label,
    this.color,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppColors.mutedOf(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: fg),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: maxLines,
            overflow: maxLines == null ? null : TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(
              color: fg,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
