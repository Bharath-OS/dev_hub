import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/media/data/utils/mime_type_resolver.dart';
import 'package:dev_hub/features/media/domain/entity/media_kind.dart';
import 'package:dev_hub/features/media/presentation/widgets/audio_message_content.dart';
import 'package:dev_hub/features/media/presentation/widgets/file_message_content.dart';
import 'package:dev_hub/features/media/presentation/widgets/image_message_content.dart';
import 'package:dev_hub/features/media/presentation/widgets/media_bubble_frame.dart';
import 'package:material_ui/material_ui.dart';

/// Chat bubble for image, document and voice messages.
///
/// Messages sent as `file` whose MIME type is an image or audio (for example
/// ones sent before images and audio picked as documents were classified) are
/// still shown with the image / audio layouts.
class MediaMessageBubble extends StatelessWidget {
  final ChatMessage message;

  const MediaMessageBubble({super.key, required this.message});

  ChatMessageType get _effectiveType {
    if (message.type != ChatMessageType.file) return message.type;
    final mimeType = (message.mimeType == null || message.mimeType!.isEmpty)
        ? resolveMimeType(message.fileName ?? '')
        : message.mimeType!;
    return switch (resolveMediaKind(mimeType)) {
      MediaKind.image => ChatMessageType.image,
      MediaKind.audio => ChatMessageType.audio,
      MediaKind.file => ChatMessageType.file,
    };
  }

  @override
  Widget build(BuildContext context) {
    return switch (_effectiveType) {
      ChatMessageType.image => MediaBubbleFrame(
          message: message,
          padding: const EdgeInsets.all(8),
          child: ImageMessageContent(message: message),
        ),
      ChatMessageType.audio => MediaBubbleFrame(
          message: message,
          child: AudioMessageContent(message: message),
        ),
      _ => MediaBubbleFrame(
          message: message,
          child: FileMessageContent(message: message),
        ),
    };
  }
}