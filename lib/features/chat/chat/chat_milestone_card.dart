import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/presentation/utils/chat_bubble_layout.dart';
import 'package:material_ui/material_ui.dart';

/// Team chat card for a completed workspace milestone.
class ChatMilestoneCard extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback? onTap;

  const ChatMilestoneCard({super.key, required this.message, this.onTap});

  @override
  Widget build(BuildContext context) {
    final headline = (message.milestoneHeadline ?? '').trim().isEmpty
        ? 'Milestone reached 🏆'
        : message.milestoneHeadline!.trim();
    final body = (message.text ?? '').trim();

    return Align(
      alignment: message.isOutgoing
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: ChatBubbleLayout.maxContentWidth(context),
        ),
        child: Material(
          color: AppColors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.emoji_events_outlined,
                        size: 18,
                        color: AppColors.successOf(context),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          headline,
                          style: AppTextStyles.bodyCompactMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.headingOf(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        message.time,
                        style: AppTextStyles.captionSmall.copyWith(
                          color: AppColors.mutedOf(context),
                        ),
                      ),
                    ],
                  ),
                  if (body.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      body,
                      style: AppTextStyles.bodyCompact.copyWith(
                        color: AppColors.mutedOf(context),
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
