import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/presentation/utils/chat_bubble_layout.dart';
import 'package:material_ui/material_ui.dart';

class ChatTextMessageBubble extends StatelessWidget {
  final ChatMessage message;

  const ChatTextMessageBubble({
    super.key,
    required this.message,
  });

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
                message.text ?? '',
                softWrap: true,
                overflow: TextOverflow.visible,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.onPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message.time,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.onPrimary.withValues(alpha: 0.8),
                      fontSize: 11,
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
          _buildSenderAvatar(),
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
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.chatSenderLabel,
                        fontSize: 13.5,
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
                        color: AppColors.chatIncomingBorder,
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
                          message.text ?? '',
                          softWrap: true,
                          overflow: TextOverflow.visible,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.headingOf(context),
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          message.time,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.chatTimestampMuted,
                            fontSize: 11,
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

  Widget _buildSenderAvatar() {
    final initial = message.senderName.isNotEmpty
        ? message.senderName[0].toUpperCase()
        : '?';

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 36,
        height: 36,
        color: AppColors.chatAvatarFill,
        child: message.senderAvatarUrl != null &&
                message.senderAvatarUrl!.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: message.senderAvatarUrl!,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) => Center(
                  child: Text(
                    initial,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.chatSenderLabel,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                placeholder: (context, url) => Center(
                  child: Text(
                    initial,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.chatSenderLabel,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              )
            : Center(
                child: Text(
                  initial,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.chatSenderLabel,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
      ),
    );
  }
}