import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/chat/chat_input_bar.dart';
import 'package:dev_hub/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:dev_hub/features/chat/presentation/widgets/chat_message_list.dart';
import 'package:dev_hub/features/chat/presentation/widgets/chat_send_failure_banner.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Self-contained team chat body for tests and screens that wire [ChatBloc].
class ChatConversationShell extends StatefulWidget {
  const ChatConversationShell({
    super.key,
    required this.teamName,
    required this.workspaceId,
    required this.teamId,
    required this.senderId,
    required this.senderName,
    this.senderAvatarUrl,
    this.onPickMedia,
    this.onPickDocument,
    this.onVoiceRecord,
  });

  final String teamName;
  final String workspaceId;
  final String teamId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  final VoidCallback? onPickMedia;
  final VoidCallback? onPickDocument;
  final VoidCallback? onVoiceRecord;

  @override
  State<ChatConversationShell> createState() => _ChatConversationShellState();
}

class _ChatConversationShellState extends State<ChatConversationShell> {
  final ScrollController _scrollController = ScrollController();
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    context.read<ChatBloc>().add(
          ChatWatchStarted(
            workspaceId: widget.workspaceId,
            teamId: widget.teamId,
          ),
        );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final offset = _scrollController.position.maxScrollExtent;
      if (animate) {
        _scrollController.animateTo(
          offset,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(offset);
      }
    });
  }

  void _sendText(String text) {
    context.read<ChatBloc>().add(
          ChatSendTextRequested(
            workspaceId: widget.workspaceId,
            teamId: widget.teamId,
            senderId: widget.senderId,
            senderName: widget.senderName,
            senderAvatarUrl: widget.senderAvatarUrl,
            text: text,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ChatBloc, ChatState>(
      listenWhen: (prev, next) => next is ChatLoaded,
      listener: (context, state) {
        if (state is ChatLoaded &&
            state.messages.length != _lastMessageCount) {
          _lastMessageCount = state.messages.length;
          _scrollToBottom(animate: _lastMessageCount > 0);
        }
      },
      child: Column(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.surfaceContainerLow,
                    AppColors.background,
                  ],
                ),
              ),
              child: BlocBuilder<ChatBloc, ChatState>(
                builder: (context, state) {
                  if (state is ChatLoading || state is ChatInitial) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is ChatFailure) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          key: const Key('chat_stream_error'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.wifi_off_rounded,
                              color: AppColors.error,
                              size: 36,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              state.message,
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Could not load messages. Check your connection and try again.',
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              key: const Key('chat_stream_retry'),
                              onPressed: () {
                                context.read<ChatBloc>().add(
                                      ChatWatchStarted(
                                        workspaceId: widget.workspaceId,
                                        teamId: widget.teamId,
                                      ),
                                    );
                              },
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  final loaded = state as ChatLoaded;
                  return ChatMessageList(
                    messages: loaded.messages,
                    currentUserId: widget.senderId,
                    scrollController: _scrollController,
                  );
                },
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ChatSendFailureBanner(),
                ChatInputBar(
                  teamName: widget.teamName,
                  onSendMessage: _sendText,
                  onPickMedia: widget.onPickMedia,
                  onPickDocument: widget.onPickDocument,
                  onVoiceRecord: widget.onVoiceRecord,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}