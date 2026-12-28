import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/errors/failure_messages.dart';
import 'package:dev_hub/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Inline banner when the latest send failed; offers retry and dismiss.
class ChatSendFailureBanner extends StatelessWidget {
  const ChatSendFailureBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatBloc, ChatState>(
      buildWhen: (prev, next) =>
          prev is ChatLoaded &&
          next is ChatLoaded &&
          (prev.sendError != next.sendError ||
              prev.pendingRetry != next.pendingRetry),
      builder: (context, state) {
        if (state is! ChatLoaded ||
            state.sendError == null ||
            state.sendError!.isEmpty ||
            state.pendingRetry == null) {
          return const SizedBox.shrink();
        }

        final onBanner = AppColors.onErrorContainerOf(context);

        return Material(
          color: AppColors.errorContainerOf(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: onBanner,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    // Bloc stores failureMessage(...); remap for safety if a
                    // raw string ever lands here.
                    failureMessage(
                      state.sendError,
                      fallback: state.sendError!,
                    ),
                    style: AppTextStyles.caption.copyWith(color: onBanner),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: state.isSending
                      ? null
                      : () => context
                          .read<ChatBloc>()
                          .add(const ChatRetrySendRequested()),
                  style: TextButton.styleFrom(foregroundColor: onBanner),
                  child: Text(
                    'Retry',
                    style: AppTextStyles.button.copyWith(color: onBanner),
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss',
                  onPressed: () => context
                      .read<ChatBloc>()
                      .add(const ChatDismissSendError()),
                  icon: const Icon(Icons.close, size: 20),
                  color: onBanner,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}