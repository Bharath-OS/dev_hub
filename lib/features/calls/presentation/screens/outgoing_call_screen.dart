import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:dev_hub/core/config/agora_config.dart';
import 'package:dev_hub/features/calls/data/agora_call_engine_impl.dart';
import 'package:dev_hub/features/calls/domain/call_constants.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/widgets/call_layout_widgets.dart' show CallBottomControlsBar, CallControlButtonSpec, CallParticipantAvatar, CallScreenBody;
import 'package:dev_hub/features/calls/presentation/widgets/call_timeout_dialog.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Outgoing / ringing UI for the caller.
class OutgoingCallScreen extends ConsumerStatefulWidget {
  final TeamCallEntity call;
  final String localFirebaseUid;

  const OutgoingCallScreen({
    super.key,
    required this.call,
    required this.localFirebaseUid,
  });

  @override
  ConsumerState<OutgoingCallScreen> createState() =>
      _OutgoingCallScreenState();
}

class _OutgoingCallScreenState extends ConsumerState<OutgoingCallScreen> {
  Timer? _timeoutTimer;
  Timer? _elapsedTimer;
  Duration _elapsed = Duration.zero;
  bool _timeoutHandled = false;
  bool _previewStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _onReady());
  }

  Future<void> _onReady() async {
    await ref.read(callRingtoneServiceProvider).playOutgoingRingback();
    _timeoutTimer = Timer(CallConstants.ringingTimeout, _onRingingTimeout);
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsed += const Duration(seconds: 1));
    });

    if (widget.call.mediaType == CallMediaType.video && AgoraConfig.isConfigured) {
      final controller = ref.read(callSessionControllerProvider);
      await controller.startLocalPreview(
        appId: AgoraConfig.appId,
        mediaType: CallMediaType.video,
      );
      if (mounted) setState(() => _previewStarted = true);
    }
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _elapsedTimer?.cancel();
    unawaited(ref.read(callRingtoneServiceProvider).stop());
    super.dispose();
  }

  String _formatElapsed(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _onRingingTimeout() async {
    if (_timeoutHandled || !mounted) return;
    _timeoutHandled = true;
    await ref.read(callRingtoneServiceProvider).stop();
    await ref.read(teamCallRepositoryProvider).endCall(
          call: widget.call,
          terminalStatus: TeamCallStatus.missed,
        );
    if (!mounted) return;
    final message = widget.call.isGroupCall
        ? 'No one picked up, try calling again.'
        : 'The person hasn\'t picked up, try calling again.';
    await showCallTimeoutDialog(
      context: context,
      message: message,
      onCallAgain: () {
        if (context.mounted) Navigator.of(context).pop();
      },
      onClose: () {
        if (context.mounted) Navigator.of(context).pop();
      },
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final key = ActiveCallKey(
      workspaceId: widget.call.workspaceId,
      teamId: widget.call.teamId,
      callId: widget.call.id,
    );
    final callAsync = ref.watch(activeTeamCallProvider(key));

    ref.listen(activeTeamCallProvider(key), (prev, next) {
      final call = next.asData?.value;
      if (call == null) return;
      if (call.status == TeamCallStatus.accepted && mounted) {
        unawaited(ref.read(callRingtoneServiceProvider).stop());
        context.openActiveCall(
          call: call,
          localFirebaseUid: widget.localFirebaseUid,
        );
      } else if (call.status == TeamCallStatus.declined && mounted) {
        unawaited(ref.read(callRingtoneServiceProvider).stop());
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              call.isGroupCall ? 'No one joined the call' : 'Call declined',
            ),
          ),
        );
      } else if (call.status == TeamCallStatus.missed && mounted) {
        unawaited(ref.read(callRingtoneServiceProvider).stop());
        context.pop();
      }
    });

    final statusLabel = callAsync.when(
      data: (c) => c?.status == TeamCallStatus.ringing ? 'Ringing…' : 'Calling…',
      loading: () => 'Ringing…',
      error: (_, _) => 'Ringing…',
    );

    final title = widget.call.displayTitleForCaller();
    final controller = ref.watch(callSessionControllerProvider);
    final engine = ref.read(callEngineFactoryProvider)();

    return Scaffold(
      body: CallScreenBody(
        backgroundColor: theme.colorScheme.surface,
        top: const SizedBox.shrink(),
        center: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (widget.call.mediaType == CallMediaType.video &&
                _previewStarted &&
                engine is AgoraCallEngineImpl &&
                engine.rtcEngine != null)
              SizedBox(
                width: 220,
                height: 300,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AgoraVideoView(
                    controller: VideoViewController(
                      rtcEngine: engine.rtcEngine!,
                      canvas: const VideoCanvas(uid: 0),
                    ),
                  ),
                ),
              )
            else
              CallParticipantAvatar(displayName: title, radius: 72),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              statusLabel,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _formatElapsed(_elapsed),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        bottom: CallBottomControlsBar(
          actions: [
            CallControlButtonSpec(
              icon: controller.muted ? Icons.mic_off_rounded : Icons.mic_rounded,
              label: 'Mute',
              onTap: controller.toggleMute,
            ),
            if (widget.call.mediaType == CallMediaType.voice)
              CallControlButtonSpec(
                icon: controller.speakerOn
                    ? Icons.volume_up_rounded
                    : Icons.hearing_rounded,
                label: 'Speaker',
                onTap: controller.toggleSpeaker,
              ),
            if (widget.call.mediaType == CallMediaType.video) ...[
              CallControlButtonSpec(
                icon: controller.videoEnabled
                    ? Icons.videocam_rounded
                    : Icons.videocam_off_rounded,
                label: 'Camera',
                onTap: controller.toggleVideo,
              ),
              CallControlButtonSpec(
                icon: Icons.cameraswitch_rounded,
                label: 'Flip',
                onTap: () => controller.engine.switchCamera(),
              ),
            ],
            CallControlButtonSpec(
              icon: Icons.call_end_rounded,
              label: 'End',
              emphasized: true,
              onTap: _cancelCall,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _cancelCall() async {
    await ref.read(callRingtoneServiceProvider).stop();
    await ref.read(teamCallRepositoryProvider).endCall(
          call: widget.call,
          terminalStatus: TeamCallStatus.ended,
        );
    if (mounted) context.pop();
  }
}