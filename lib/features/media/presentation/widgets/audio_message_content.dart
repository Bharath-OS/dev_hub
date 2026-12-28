import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/chat/data/chat_message_model.dart';
import 'package:dev_hub/features/media/presentation/bloc/audio_playback_cubit.dart';
import 'package:dev_hub/features/media/presentation/utils/media_formatters.dart';
import 'package:dev_hub/features/media/presentation/widgets/voice_waveform.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AudioMessageContent extends StatelessWidget {
  final ChatMessage message;

  const AudioMessageContent({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final durationMs = message.durationMs;
    return BlocProvider(
      key: ValueKey(message.id),
      create: (_) => AudioPlaybackCubit(
        url: message.mediaUrl ?? '',
        knownDuration: durationMs == null
            ? null
            : Duration(milliseconds: durationMs),
      ),
      child: _AudioPlayerRow(message: message),
    );
  }
}

class _AudioPlayerRow extends StatelessWidget {
  final ChatMessage message;

  const _AudioPlayerRow({required this.message});

  @override
  Widget build(BuildContext context) {
    final isOutgoing = message.isOutgoing;
    // Play circle fill. Keep [primaryFillOf] for incoming; white for outgoing.
    final circleBg = isOutgoing
        ? AppColors.onPrimary
        : AppColors.primaryFillOf(context);
    // Waveform / accent stroke on the bubble or card surface — never reuse
    // [primaryFillOf] as a foreground on dark cards.
    final waveActive = isOutgoing
        ? AppColors.onPrimary
        : AppColors.primaryTextOf(context);
    final inactive = isOutgoing
        ? AppColors.onPrimary.withValues(alpha: 0.4)
        : AppColors.mutedOf(context);
    final labelColor = isOutgoing
        ? AppColors.onPrimary.withValues(alpha: 0.85)
        : AppColors.mutedOf(context);
    // Matching foreground for [circleBg] (≥ AA in both themes).
    final iconColor = isOutgoing
        ? AppColors.primary
        : AppColors.onPrimaryFillOf(context);

    return BlocBuilder<AudioPlaybackCubit, AudioPlaybackState>(
      builder: (context, state) {
        final total = state.duration;
        final progress = (total == null || total.inMilliseconds == 0)
            ? 0.0
            : (state.position.inMilliseconds / total.inMilliseconds).clamp(
                0.0,
                1.0,
              );
        final showPosition =
            state.status == AudioPlaybackStatus.playing ||
            state.status == AudioPlaybackStatus.paused;
        final label = total == null
            ? (message.audioDuration ?? '')
            : showPosition
            ? '${formatDuration(state.position)} / ${formatDuration(total)}'
            : formatDuration(total);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: message.mediaUrl == null
                  ? null
                  : () => context.read<AudioPlaybackCubit>().togglePlayback(),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: circleBg,
                  shape: BoxShape.circle,
                ),
                child: _PlaybackIcon(status: state.status, color: iconColor),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 150,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  VoiceWaveform(
                    seed: message.id,
                    progress: progress,
                    activeColor: waveActive,
                    inactiveColor: inactive,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    state.status == AudioPlaybackStatus.failed
                        ? 'Could not play'
                        : label,
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11,
                      color: labelColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PlaybackIcon extends StatelessWidget {
  final AudioPlaybackStatus status;
  final Color color;

  const _PlaybackIcon({required this.status, required this.color});

  @override
  Widget build(BuildContext context) {
    if (status == AudioPlaybackStatus.loading) {
      return Padding(
        padding: const EdgeInsets.all(13),
        child: CircularProgressIndicator(strokeWidth: 2.5, color: color),
      );
    }
    return Icon(
      switch (status) {
        AudioPlaybackStatus.playing => Icons.pause_rounded,
        AudioPlaybackStatus.failed => Icons.refresh_rounded,
        _ => Icons.play_arrow_rounded,
      },
      color: color,
      size: 28,
    );
  }
}
