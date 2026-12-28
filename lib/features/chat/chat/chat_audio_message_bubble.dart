import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:material_ui/material_ui.dart';

class ChatAudioMessageBubble extends StatefulWidget {
  final ChatMessage message;

  const ChatAudioMessageBubble({
    super.key,
    required this.message,
  });

  @override
  State<ChatAudioMessageBubble> createState() => _ChatAudioMessageBubbleState();
}

class _ChatAudioMessageBubbleState extends State<ChatAudioMessageBubble>
    with SingleTickerProviderStateMixin {
  bool _isPlaying = false;
  late AnimationController _animationController;

  final List<double> _waveformHeights = const [
    10, 14, 8, 22, 26, 12, 24, 8, 14, 6, 26, 16, 22, 10, 18, 12, 24, 16, 28, 12, 20, 8
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );

    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _isPlaying = false;
        });
        _animationController.reset();
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _togglePlayback() {
    setState(() {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _animationController.forward();
      } else {
        _animationController.stop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          _buildSenderAvatar(),
          const SizedBox(width: 10),

          // Audio bubble column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Sender name
                Padding(
                  padding: const EdgeInsets.only(left: 2, bottom: 6),
                  child: Text(
                    widget.message.senderName,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.accentOf(context),
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                // Audio bubble container
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.onPrimaryOf(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.borderOf(context),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.headingOf(context).withValues(alpha: 0.02),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Play button + Waveform row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Play / Pause circular button
                          GestureDetector(
                            onTap: _togglePlayback,
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: AppColors.chatOutgoingBubble,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: AppColors.onPrimaryOf(context),
                                size: 28,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),

                          // Waveform visualizer
                          Expanded(
                            child: AnimatedBuilder(
                              animation: _animationController,
                              builder: (context, child) {
                                final progress = _animationController.value;
                                return SizedBox(
                                  height: 32,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: List.generate(
                                      _waveformHeights.length,
                                      (index) {
                                        final barProgress = index /
                                            _waveformHeights.length;
                                        final isPlayed = barProgress <= progress;
                                        final height = _waveformHeights[index];

                                        return Container(
                                          width: 3.2,
                                          height: height,
                                          decoration: BoxDecoration(
                                            color: _isPlaying
                                                ? (isPlayed
                                                    ? AppColors
                                                        .chatOutgoingBubble
                                                    : AppColors
                                                        .chatIncomingWaveInactive)
                                                : AppColors.chatOutgoingBubble,
                                            borderRadius:
                                                BorderRadius.circular(2),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Duration & Timestamp row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 58),
                            child: Text(
                              widget.message.audioDuration ?? '0:12',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 11,
                                color: AppColors.mutedOf(context),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Text(
                            widget.message.time,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 11,
                              color: AppColors.mutedOf(context),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSenderAvatar() {
    final initial = widget.message.senderName.isNotEmpty
        ? widget.message.senderName[0].toUpperCase()
        : '?';

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 36,
        height: 36,
        color: AppColors.pillOf(context),
        child: widget.message.senderAvatarUrl != null &&
                widget.message.senderAvatarUrl!.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: widget.message.senderAvatarUrl!,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) => Center(
                  child: Text(
                    initial,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.accentOf(context),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                placeholder: (context, url) => Center(
                  child: Text(
                    initial,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.accentOf(context),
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
                    color: AppColors.accentOf(context),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
      ),
    );
  }
}
