import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/media/presentation/bloc/media_bloc.dart';
import 'package:dev_hub/features/media/presentation/utils/media_file_icon.dart';
import 'package:dev_hub/features/media/presentation/utils/media_formatters.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// A document (PDF, Office file, archive, ...). Tapping downloads it and opens
/// it with an external app.
class FileMessageContent extends StatelessWidget {
  final ChatMessage message;

  const FileMessageContent({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final fileName = message.fileName ?? message.text ?? 'Document';
    final url = message.mediaUrl;
    final isOutgoing = message.isOutgoing;
    final titleColor = isOutgoing
        ? AppColors.onPrimary
        : AppColors.headingOf(context);
    final subtitleColor = isOutgoing
        ? AppColors.onPrimary.withValues(alpha: 0.8)
        : AppColors.mutedOf(context);
    final iconColor = isOutgoing ? AppColors.onPrimaryFillOf(context) : AppColors.primaryTextOf(context);

    return Semantics(
      button: url != null,
      label: 'Open file $fileName',
      child: Tooltip(
        message: 'Open file',
        child: InkWell(
          key: const Key('chat_view_file'),
          onTap: url == null
              ? null
              : () => context.read<MediaBloc>().add(
                    MediaDocumentOpenRequested(
                      url: url,
                      fileName: fileName,
                      mimeType: message.mimeType,
                    ),
                  ),
          borderRadius: BorderRadius.circular(12),
          child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isOutgoing
                  ? AppColors.onPrimary.withValues(alpha: 0.18)
                  : AppColors.pillOf(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: BlocBuilder<MediaBloc, MediaState>(
              buildWhen: (previous, current) =>
                  _isOpening(previous) != _isOpening(current),
              builder: (context, state) {
                if (_isOpening(state)) {
                  return Padding(
                    padding: const EdgeInsets.all(12),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: iconColor,
                    ),
                  );
                }
                return Icon(
                  iconForFile(fileName: fileName, mimeType: message.mimeType),
                  color: iconColor,
                );
              },
            ),
          ),
          const SizedBox(width: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 190),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  fileName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: titleColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (message.fileSizeBytes != null)
                  Text(
                    formatFileSize(message.fileSizeBytes!),
                    style: AppTextStyles.caption.copyWith(
                      color: subtitleColor,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
        ),
      ),
    );
  }

  bool _isOpening(MediaState state) =>
      state is MediaDocumentOpening && state.url == message.mediaUrl;
}