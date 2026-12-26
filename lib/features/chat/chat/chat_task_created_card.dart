import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/presentation/utils/chat_bubble_layout.dart';
import 'package:material_ui/material_ui.dart';

class ChatTaskCreatedCard extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback? onTap;

  const ChatTaskCreatedCard({
    super.key,
    required this.message,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final creator = message.senderName;
    final title = message.taskTitle?.trim().isNotEmpty == true
        ? message.taskTitle!.trim()
        : 'a task';
    final assignees = message.assigneeLogins;

    final baseStyle = AppTextStyles.body.copyWith(
      fontSize: 14,
      color: AppColors.mutedOf(context),
      height: 1.4,
    );
    final boldStyle = baseStyle.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.headingOf(context),
    );

    final spans = <InlineSpan>[
      TextSpan(text: creator, style: boldStyle),
      TextSpan(text: ' created ', style: baseStyle),
      TextSpan(text: title, style: boldStyle),
    ];

    if (assignees.isEmpty) {
      spans.add(TextSpan(text: '.', style: baseStyle));
    } else {
      spans.add(TextSpan(text: ' and assigned to ', style: baseStyle));
      for (var i = 0; i < assignees.length; i++) {
        if (i > 0) {
          spans.add(
            TextSpan(
              text: i == assignees.length - 1 ? ' and ' : ', ',
              style: baseStyle,
            ),
          );
        }
        spans.add(TextSpan(text: assignees[i], style: boldStyle));
      }
      spans.add(TextSpan(text: '.', style: baseStyle));
    }

    return Align(
      alignment:
          message.isOutgoing ? Alignment.centerRight : Alignment.centerLeft,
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
                boxShadow: [
                  BoxShadow(
                    color: AppColors.chatBubbleShadow(context),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.assignment_turned_in_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Task created',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontSize: 14,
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
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.mutedOf(context),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text.rich(
                    TextSpan(children: spans),
                    softWrap: true,
                    overflow: TextOverflow.visible,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
