import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

/// Workspace hub row for announcements and teams.
class WorkspaceGroupListTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? timeLabel;
  final Widget leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showPin;
  final bool showDivider;

  const WorkspaceGroupListTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.leading,
    this.trailing,
    this.timeLabel,
    this.onTap,
    this.showPin = false,
    this.showDivider = false,
  });

  @override
  Widget build(BuildContext context) {
    final isChatEntry = subtitle.toLowerCase().contains('chat');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: AppColors.cardOf(context),
          child: InkWell(
            key: isChatEntry ? const Key('team_chat_entry') : null,
            onTap: onTap,
            child: Semantics(
              button: onTap != null,
              label: isChatEntry ? 'Open team chat for $title' : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    leading,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTextStyles.title.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.headingOf(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              if (isChatEntry) ...[
                                Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 14,
                                  color: AppColors.primaryContainer,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Expanded(
                                child: Text(
                                  subtitle,
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 13,
                                    color: isChatEntry
                                        ? AppColors.primaryContainer
                                        : AppColors.mutedOf(context),
                                    fontWeight: isChatEntry
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: 4),
                      trailing!,
                    ] else if (showPin || timeLabel != null) ...[
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (timeLabel != null)
                            Text(
                              timeLabel!,
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.mutedOf(context),
                              ),
                            ),
                          if (showPin) ...[
                            const SizedBox(height: 4),
                            Icon(
                              Icons.push_pin_outlined,
                              size: 14,
                              color: AppColors.mutedOf(context),
                            ),
                          ],
                        ],
                      ),
                    ] else
                      Icon(
                        isChatEntry
                            ? Icons.chat_bubble_outline_rounded
                            : Icons.chevron_right_rounded,
                        color: isChatEntry
                            ? AppColors.primaryContainer
                            : AppColors.outline,
                        size: 22,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (showDivider) const Divider(height: 1, indent: 74, endIndent: 14),
      ],
    );
  }
}
