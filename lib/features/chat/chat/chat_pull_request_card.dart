import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:flutter/material.dart';

class ChatPullRequestCard extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback? onViewGitHub;

  const ChatPullRequestCard({
    super.key,
    required this.message,
    this.onViewGitHub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header & Info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row with GitHub logo and "Pull Request Opened"
                Row(
                  children: [
                    Image.asset(
                      'assets/app_icon/github_logo.png',
                      width: 20,
                      height: 20,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.merge_type_rounded,
                        size: 20,
                        color: Color(0xFF1B1B24),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Pull Request Opened',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1B1B24),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // PR title (italicized)
                Text(
                  message.prTitle ?? 'feat: implement GitHub OAuth login',
                  style: AppTextStyles.body.copyWith(
                    fontSize: 13.5,
                    fontStyle: FontStyle.italic,
                    color: const Color(0xFF464555),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 6),

                // Task reference
                Text(
                  message.prTask ?? 'Task #42 - Build Login Screen',
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 13,
                    color: const Color(0xFF777587),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),

          // Divider
          const Divider(
            height: 1,
            thickness: 1,
            color: Color(0xFFF3F4F6),
          ),

          // Bottom Action Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // View on GitHub button
                InkWell(
                  onTap: onViewGitHub ??
                      () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Opening ${message.prTitle ?? "Pull Request"} on GitHub...',
                            ),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: const Color(0xFF3525CD),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                  borderRadius: BorderRadius.circular(4),
                  child: Row(
                    children: [
                      Text(
                        'View on GitHub',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF3525CD),
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.open_in_new_rounded,
                        size: 14,
                        color: Color(0xFF3525CD),
                      ),
                    ],
                  ),
                ),

                // Timestamp
                Text(
                  message.time,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 11,
                    color: const Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
