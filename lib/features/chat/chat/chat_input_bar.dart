import 'dart:math' as math;

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/domain/chat_mentions.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class ChatInputBar extends StatefulWidget {
  final String teamName;
  final ValueChanged<String> onSendMessage;
  final VoidCallback? onVoiceRecord;
  final VoidCallback? onAttachmentTap;
  final VoidCallback? onCreateTask;
  final VoidCallback? onPickMedia;
  final VoidCallback? onPickDocument;

  /// Replaces the input row while a voice message is being recorded.
  final Widget? recordingBar;

  /// GitHub usernames offered after the user types `@`.
  final List<String> mentionUsernames;

  /// Document attachments. Announcement channels allow photos and voice only.
  final bool allowDocuments;

  const ChatInputBar({
    super.key,
    required this.teamName,
    required this.onSendMessage,
    this.onVoiceRecord,
    this.onAttachmentTap,
    this.onCreateTask,
    this.onPickMedia,
    this.onPickDocument,
    this.recordingBar,
    this.mentionUsernames = const [],
    this.allowDocuments = true,
  });

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  late final TextEditingController _controller;
  bool _hasText = false;
  List<String> _mentionSuggestions = const [];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _controller.addListener(_onComposerChanged);
  }

  void _onComposerChanged() {
    final hasText = _controller.text.trim().isNotEmpty;
    final selection = _controller.selection;
    final cursor = selection.isValid
        ? selection.baseOffset
        : _controller.text.length;
    if (_completeFinishedUsername(cursor)) return;
    final query = ChatMentions.queryAt(_controller.text, cursor);
    final suggestions = query == null
        ? const <String>[]
        : ChatMentions.filterUsernames(widget.mentionUsernames, query.query);
    if (hasText != _hasText ||
        suggestions.join() != _mentionSuggestions.join()) {
      setState(() {
        _hasText = hasText;
        _mentionSuggestions = suggestions;
      });
    }
  }

  /// When the typed `@username` is finished with a space, store the team username.
  bool _completeFinishedUsername(int cursor) {
    final text = _controller.text;
    if (cursor <= 0 || cursor > text.length || text[cursor - 1] != ' ') {
      return false;
    }
    final query = ChatMentions.queryAt(text, cursor - 1);
    if (query == null || query.query.isEmpty) return false;
    final matches = widget.mentionUsernames
        .where((name) => name.toLowerCase() == query.query.toLowerCase())
        .toList();
    if (matches.length != 1) return false;
    final canonical = '@${matches.first} ';
    final current = text.substring(query.start, cursor);
    if (current == canonical) return false;
    final next = text.replaceRange(query.start, cursor, canonical);
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(
        offset: query.start + canonical.length,
      ),
    );
    return true;
  }

  void _insertMention(String username) {
    final cursor = _controller.selection.isValid
        ? _controller.selection.baseOffset
        : _controller.text.length;
    final inserted = ChatMentions.insert(
      text: _controller.text,
      cursor: cursor,
      username: username,
    );
    _controller.value = TextEditingValue(
      text: inserted.text,
      selection: TextSelection.collapsed(offset: inserted.cursor),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleSend() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) {
      widget.onSendMessage(text);
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 14,
        right: 14,
        top: 10,
        bottom: math.max(
          10,
          MediaQuery.of(context).viewInsets.bottom > 0 ? 10 : 20,
        ),
      ),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        boxShadow: [
          BoxShadow(
            color: AppColors.accentOf(context).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: Offset(0, -2),
          ),
        ],
        border: Border(
          top: BorderSide(
            color: AppColors.borderOf(context).withValues(alpha: 0.9),
            width: 1,
          ),
        ),
      ),
      child:
          widget.recordingBar ??
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_mentionSuggestions.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 160),
                  child: Material(
                    key: const Key('chat_mention_suggestions'),
                    color: AppColors.cardOf(context),
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final username in _mentionSuggestions)
                          ListTile(
                            key: Key('chat_mention_option_$username'),
                            dense: true,
                            title: Text('@$username'),
                            onTap: () => _insertMention(username),
                          ),
                      ],
                    ),
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Tooltip(
                    message: 'Attach photo or file',
                    child: Semantics(
                      button: true,
                      label: 'Attach photo or file',
                      child: InkWell(
                        key: Key('chat_attach_button'),
                        onTap:
                            widget.onAttachmentTap ??
                            () => _showAttachmentBottomSheet(context),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.pageOf(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.borderOf(context),
                            ),
                          ),
                          child: Icon(
                            Icons.attach_file_rounded,
                            color: AppColors.mutedOf(context),
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: 44,
                        maxHeight: 140,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.borderOf(context),
                          ),
                        ),
                        child: TextField(
                          key: Key('chat_compose_field'),
                          controller: _controller,
                          minLines: 1,
                          maxLines: 5,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                          style: AppTextStyles.bodyCompact.copyWith(
                            color: AppColors.headingOf(context),
                          ),
                          decoration: InputDecoration(
                            hintText: 'Message ${widget.teamName}',
                            hintStyle: AppTextStyles.bodyCompact.copyWith(
                              color: AppColors.mutedOf(context),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Tooltip(
                    message: _hasText ? 'Send message' : 'Record voice message',
                    child: Semantics(
                      label: _hasText ? 'Send message' : 'Record voice message',
                      button: true,
                      child: GestureDetector(
                        key: const Key('chat_compose_action'),
                        onTap: () {
                          if (_hasText) {
                            _handleSend();
                          } else if (kIsWeb) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Voice messages are not available on web. Use the mobile app.',
                                ),
                                behavior: SnackBarBehavior.floating,
                                duration: Duration(seconds: 3),
                              ),
                            );
                          } else if (widget.onVoiceRecord != null) {
                            widget.onVoiceRecord!();
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Hold to record voice note...'),
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: AppColors.primaryContainer,
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primaryFillOf(context),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryFillOf(
                                  context,
                                ).withValues(alpha: 0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(scale: animation, child: child),
                            child: Icon(
                              _hasText ? Icons.send_rounded : Icons.mic_rounded,
                              key: ValueKey<bool>(_hasText),
                              color: AppColors.onPrimaryFillOf(context),
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
    );
  }

  void _showAttachmentBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderOf(context),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Share with ${widget.teamName}',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.headingOf(context),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildAttachmentOption(
                      key: const Key('chat_attach_photo'),
                      icon: Icons.image_outlined,
                      label: 'Photo',
                      semanticsLabel: 'Share photo or image',
                      color: AppColors.successOf(context),
                      onTap: () {
                        Navigator.pop(bottomSheetContext);
                        if (widget.onPickMedia != null) {
                          widget.onPickMedia!();
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Media picker coming soon'),
                            ),
                          );
                        }
                      },
                    ),
                    if (widget.allowDocuments)
                      _buildAttachmentOption(
                        key: const Key('chat_attach_file'),
                        icon: Icons.description_outlined,
                        label: 'File',
                        semanticsLabel: 'Share file or document',
                        color: AppColors.infoOf(context),
                        onTap: () {
                          Navigator.pop(bottomSheetContext);
                          if (widget.onPickDocument != null) {
                            widget.onPickDocument!();
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Document picker coming soon'),
                              ),
                            );
                          }
                        },
                      ),
                    if (widget.onCreateTask != null)
                      _buildAttachmentOption(
                        key: Key('chat_attach_task'),
                        icon: Icons.add_task_rounded,
                        label: 'Task',
                        semanticsLabel: 'Create task',
                        color: AppColors.accentOf(context),
                        onTap: () {
                          Navigator.pop(bottomSheetContext);
                          widget.onCreateTask!();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAttachmentOption({
    Key? key,
    required IconData icon,
    required String label,
    required String semanticsLabel,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              SizedBox(height: 8),
              Text(
                label,
                style: AppTextStyles.captionSmall.copyWith(
                  color: AppColors.mutedOf(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
