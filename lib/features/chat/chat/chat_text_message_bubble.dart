import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/presentation/utils/chat_bubble_layout.dart';
import 'package:dev_hub/features/chat/presentation/utils/chat_text_wrapping.dart';
import 'package:material_ui/material_ui.dart';

class ChatTextMessageBubble extends StatelessWidget {
  final ChatMessage message;

  const ChatTextMessageBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    if (message.isOutgoing) {
      return _buildOutgoingBubble(context);
    } else {
      return _buildIncomingBubble(context);
    }
  }

  Widget _buildOutgoingBubble(BuildContext context) {
    final sideInset = ChatBubbleLayout.outgoingSideInset(context);
    final maxWidth = ChatBubbleLayout.maxContentWidth(
      context,
      extraHorizontalInset: sideInset,
    );

    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.only(
            left: 14,
            right: 14,
            top: 12,
            bottom: 8,
          ),
          decoration: BoxDecoration(
            color: AppColors.chatOutgoingBubble,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.chatOutgoingBubble.withValues(alpha: 0.15),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                breakLongChatTokens(message.text ?? ''),
                softWrap: true,
                overflow: TextOverflow.clip,
                style: AppTextStyles.bodyCompact.copyWith(
                  color: AppColors.onPrimary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message.time,
                    style: AppTextStyles.captionSmall.copyWith(
                      color: AppColors.onPrimary.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.done_all,
                    size: 14,
                    color: AppColors.onPrimary.withValues(alpha: 0.85),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIncomingBubble(BuildContext context) {
    final maxWidth = ChatBubbleLayout.maxContentWidth(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSenderAvatar(context),
          const SizedBox(width: 10),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 2, bottom: 6),
                    child: Text(
                      message.senderName,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.accentOf(context),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.cardOf(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.borderOf(context),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.chatBubbleShadow(context),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          breakLongChatTokens(message.text ?? ''),
                          softWrap: true,
                          overflow: TextOverflow.clip,
                          style: AppTextStyles.bodyCompact.copyWith(
                            color: AppColors.headingOf(context),
                            height: 1.4,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          message.time,
                          style: AppTextStyles.captionSmall.copyWith(
                            color: AppColors.mutedOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSenderAvatar(BuildContext context) {
    final initial = message.senderName.isNotEmpty
        ? message.senderName[0].toUpperCase()
        : '?';
    final fill = AppColors.pillOf(context);
    final fg = AppColors.accentOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 36,
        height: 36,
        color: fill,
        child: message.senderAvatarUrl != null &&
                message.senderAvatarUrl!.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: message.senderAvatarUrl!,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) => Center(
                  child: Text(
                    initial,
                    style: AppTextStyles.bodyCompactMedium.copyWith(
                      color: fg,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                placeholder: (context, url) => Center(
                  child: Text(
                    initial,
                    style: AppTextStyles.bodyCompactMedium.copyWith(
                      color: fg,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              )
            : Center(
                child: Text(
                  initial,
                  style: AppTextStyles.bodyCompactMedium.copyWith(
                    color: fg,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
      ),
    );
  }
}
