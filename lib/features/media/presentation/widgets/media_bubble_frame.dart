import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/chat/presentation/utils/chat_bubble_layout.dart';
import 'package:dev_hub/features/media/presentation/widgets/media_sender_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// Bubble chrome shared by image, document and voice messages. Mirrors the
/// text bubble: outgoing on the right, incoming on the left with avatar and
/// sender name, both sized to their content.
class MediaBubbleFrame extends StatelessWidget {
  final ChatMessage message;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const MediaBubbleFrame({
    super.key,
    required this.message,
    required this.child,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    if (message.isOutgoing) {
      return _OutgoingFrame(message: message, padding: padding, child: child);
    }
    return _IncomingFrame(message: message, padding: padding, child: child);
  }
}

class _OutgoingFrame extends StatelessWidget {
  final ChatMessage message;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const _OutgoingFrame({
    required this.message,
    required this.child,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final maxWidth = ChatBubbleLayout.maxContentWidth(context);
    final sideInset = ChatBubbleLayout.outgoingSideInset(context);

    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Container(
          margin: EdgeInsets.only(bottom: 16, left: sideInset),
          padding: padding ??
              const EdgeInsets.only(left: 14, right: 14, top: 12, bottom: 8),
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
              child,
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
}

class _IncomingFrame extends StatelessWidget {
  final ChatMessage message;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const _IncomingFrame({
    required this.message,
    required this.child,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final maxWidth = ChatBubbleLayout.maxContentWidth(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MediaSenderAvatar(
            name: message.senderName,
            avatarUrl: message.senderAvatarUrl,
          ),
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
                  padding: padding ?? const EdgeInsets.all(14),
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
                      child,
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
}