import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../chat/chat/chat_app_bar.dart';
import '../../../chat/chat/chat_input_bar.dart';
import '../../../chat/chat/chat_text_message_bubble.dart';

class TeamChatScreen extends StatefulWidget {
  final TeamEntity team;
  final Widget? floatingActionButton;
  final VoidCallback? onTasksTap;

  const TeamChatScreen({
    super.key,
    required this.team,
    this.floatingActionButton,
    this.onTasksTap,
  });

  @override
  State<TeamChatScreen> createState() => _TeamChatScreenState();
}

class _TeamChatScreenState extends State<TeamChatScreen> {
  final List<ChatMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _handleSendMessage(String text) {
    final now = DateTime.now();
    final timeStr = DateFormat('h:mm a').format(now);

    final newMessage = ChatMessage(
      id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
      senderName: 'You',
      time: timeStr,
      isOutgoing: true,
      type: ChatMessageType.text,
      text: text,
      status: ChatMessageStatus.read,
    );

    setState(() {
      _messages.add(newMessage);
    });

    // Scroll to bottom smoothly
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final teamName = widget.team.name.isNotEmpty
        ? widget.team.name
        : 'Frontend Team';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ChatAppBar(
        team: widget.team,
        teamTitle: teamName,
        onTasksTap: widget.onTasksTap,
      ),
      floatingActionButton: widget.floatingActionButton,
      body: SafeArea(
        child: Column(
          children: [
            // Center content area
            Expanded(
              child: _messages.isEmpty
                  ? _buildEmptyState(teamName)
                  : ListView.builder(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 12,
                      ),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        return ChatTextMessageBubble(message: _messages[index]);
                      },
                    ),
            ),

            // Bottom interactive message typing area
            ChatInputBar(
              teamName: teamName,
              onSendMessage: _handleSendMessage,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String teamName) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFE2DFFF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 34,
                color: Color(0xFF3525CD),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'No messages yet',
              style: AppTextStyles.title.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.headingTextColor,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Start messaging with the $teamName team',
              style: AppTextStyles.caption.copyWith(
                fontSize: 13,
                color: AppColors.mutedTextColor,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
