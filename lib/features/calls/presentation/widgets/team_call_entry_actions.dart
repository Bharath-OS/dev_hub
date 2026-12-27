import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/platform/is_web_platform.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Labeled entry points to start a team voice or video call.
///
/// Used from team chat / team info and asserted by entry-point widget tests.
/// On web, buttons stay visible but disabled with a mobile-only tooltip so
/// they do not contradict the Calls tab placeholder.
class TeamCallEntryActions extends ConsumerWidget {
  static const voiceKey = Key('entry-start-voice-call');
  static const videoKey = Key('entry-start-video-call');
  static const voiceTooltip = 'Start voice call';
  static const videoTooltip = 'Start video call';
  static const webUnavailableTooltip = 'Calls are available in the mobile app';

  final VoidCallback? onVoiceCall;
  final VoidCallback? onVideoCall;
  final Color? iconColor;

  const TeamCallEntryActions({
    super.key,
    required this.onVoiceCall,
    required this.onVideoCall,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final web = ref.watch(isWebPlatformProvider);
    final color = iconColor ?? AppColors.headingOf(context);
    final muted = color.withValues(alpha: web ? 0.38 : 1);
    final style = IconButton.styleFrom(
      foregroundColor: muted,
      padding: const EdgeInsets.all(8),
      minimumSize: const Size(40, 40),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: voiceKey,
          tooltip: web ? webUnavailableTooltip : voiceTooltip,
          style: style,
          icon: Icon(Icons.call_outlined, color: muted, size: 22),
          onPressed: web ? null : onVoiceCall,
        ),
        IconButton(
          key: videoKey,
          tooltip: web ? webUnavailableTooltip : videoTooltip,
          style: style,
          icon: Icon(Icons.videocam_outlined, color: muted, size: 22),
          onPressed: web ? null : onVideoCall,
        ),
      ],
    );
  }
}
