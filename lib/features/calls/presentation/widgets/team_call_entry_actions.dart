import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Labeled entry points to start a team voice or video call.
///
/// Used from team chat / team info and asserted by entry-point widget tests.
class TeamCallEntryActions extends StatelessWidget {
  static const voiceKey = Key('entry-start-voice-call');
  static const videoKey = Key('entry-start-video-call');
  static const voiceTooltip = 'Start voice call';
  static const videoTooltip = 'Start video call';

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
  Widget build(BuildContext context) {
    final color = iconColor ?? AppColors.headingOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: voiceKey,
          tooltip: voiceTooltip,
          icon: Icon(Icons.call_outlined, color: color, size: 22),
          onPressed: onVoiceCall,
        ),
        IconButton(
          key: videoKey,
          tooltip: videoTooltip,
          icon: Icon(Icons.videocam_outlined, color: color, size: 24),
          onPressed: onVideoCall,
        ),
      ],
    );
  }
}
