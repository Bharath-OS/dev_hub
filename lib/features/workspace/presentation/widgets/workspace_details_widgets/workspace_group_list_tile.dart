import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:flutter/material.dart';

/// WhatsApp-style group/team row used under a workspace.
class WorkspaceGroupListTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? timeLabel;
  final Widget leading;
  final VoidCallback? onTap;
  final bool showPin;

  const WorkspaceGroupListTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.leading,
    this.timeLabel,
    this.onTap,
    this.showPin = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.headingTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 13,
                      color: AppColors.mutedTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (showPin || timeLabel != null) ...[
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (timeLabel != null)
                    Text(
                      timeLabel!,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 12,
                        color: AppColors.mutedTextColor,
                      ),
                    ),
                  if (showPin) ...[
                    const SizedBox(height: 4),
                    const Icon(
                      Icons.push_pin,
                      size: 14,
                      color: AppColors.mutedTextColor,
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
