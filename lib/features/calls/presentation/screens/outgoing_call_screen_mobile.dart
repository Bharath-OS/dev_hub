import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:dev_hub/core/config/agora_config.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/data/agora_call_engine_impl.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/calls/domain/call_constants.dart';
import 'package:dev_hub/features/calls/domain/call_lifecycle.dart';
import 'package:dev_hub/features/calls/domain/call_ringtone_service.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/call_user_messages.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/widgets/call_layout_widgets.dart'
    show
        CallBottomControlsBar,
        CallControlButtonSpec,
        CallParticipantAvatar,
        CallScreenBody;
import 'package:dev_hub/features/calls/presentation/widgets/call_timeout_dialog.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  ConsumerState<OutgoingCallScreen> createState() => _OutgoingCallScreenState();
}

class _OutgoingCallScreenState extends ConsumerState<OutgoingCallScreen> {
  Timer? _timeoutTimer;
  bool _timeoutHandled = false;
  bool _closing = false;
  bool _previewStarted = false;
  String? _previewError;
  bool _keepOccupationOnDispose = false;
  CallRingtoneService? _ringtone;
  CallUiOccupationNotifier? _occupation;

  CallRingtoneService get _ringtoneService {
    final cached = _ringtone;
    if (cached != null) return cached;
    final service = ref.read(callRingtoneServiceProvider);
    _ringtone = service;
    return service;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _occupation = ref.read(callUiOccupationProvider.notifier);
      _occupation!.occupy(widget.call.id);
      _onReady();
    });
  }

  void _clearOccupation() {
    _occupation?.clearIf(widget.call.id);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Capture before dispose — using ref after unmount is unsafe.
    _ringtone ??= ref.read(callRingtoneServiceProvider);
  }

  Future<void> _onReady() async {
    await _ringtoneService.playOutgoingRingback();
    _timeoutTimer = Timer(CallConstants.ringingTimeout, _onRingingTimeout);

    if (widget.call.mediaType == CallMediaType.video &&
        AgoraConfig.isConfigured) {
      final controller = ref.read(callSessionControllerProvider);
      try {
        await controller.startLocalPreview(
          appId: AgoraConfig.appId,
          mediaType: CallMediaType.video,
        );
        if (mounted) {
          setState(() {
            _previewStarted = true;
            _previewError = null;
          });
        }
      } catch (e) {
        debugPrint('Outgoing preview failed (hidden raw): $e');
        if (mounted) {
          setState(() {
            _previewStarted = false;
            _previewError = CallUserMessages.previewFailed;
          });
        }
      }
    }
  }

  void _popOnce() {
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) router.pop();
      return;
    }
    final nav = Navigator.maybeOf(context);
    if (nav != null && nav.canPop()) nav.pop();
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    if (!_keepOccupationOnDispose) {
      _clearOccupation();
    }
    final ringtone = _ringtone;
    if (ringtone != null) {
      unawaited(ringtone.stop());
    }
    super.dispose();
  }

  Future<void> _onRingingTimeout() async {
    if (_timeoutHandled || _closing || !mounted) return;
    _timeoutHandled = true;
    _closing = true;
    final messenger = ScaffoldMessenger.maybeOf(context);
    await _ringtoneService.stop();
    var writeFailed = false;
    try {
      await ref
          .read(teamCallRepositoryProvider)
          .endCall(call: widget.call, terminalStatus: TeamCallStatus.missed);
    } catch (e) {
      debugPrint('Outgoing timeout write failed (hidden raw): $e');
      writeFailed = true;
    }
    _clearOccupation();
    if (!mounted) return;
    if (writeFailed) {
      _popOnce();
      messenger?.showSnackBar(
        const SnackBar(content: Text(CallUserMessages.timeoutWriteFailed)),
      );
      return;
    }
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
    _popOnce();
  }

  ({String name, String avatarUrl}) _localIdentity() {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) {
      final user = auth.user;
      final name = user.displayName.isNotEmpty
          ? user.displayName
          : user.githubUsername;
      return (name: name, avatarUrl: user.avatarUrl ?? '');
    }
    return (
      name: widget.call.callerName,
      avatarUrl: widget.call.callerAvatarUrl,
    );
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
      if (next.hasError) {
        if (_closing) return;
        if (prev?.hasError ?? false) return;
        unawaited(_dismissForListenError());
        return;
      }
      final call = next.asData?.value;
      if (call == null) return;
      if (call.status == TeamCallStatus.accepted && mounted) {
        unawaited(_ringtoneService.stop());
        // Keep occupation — in-call screen takes over the same call id.
        _keepOccupationOnDispose = true;
        context.openActiveCall(
          call: call,
          localFirebaseUid: widget.localFirebaseUid,
        );
        return;
      }
      final reason = CallLifecycle.reasonForRemoteStatus(call.status);
      if (reason == null || !mounted || _closing) return;
      _closing = true;
      unawaited(_ringtoneService.stop());
      _clearOccupation();
      final messenger = ScaffoldMessenger.maybeOf(context);
      _popOnce();
      final message = call.isGroupCall && reason == CallEndReason.remoteDeclined
          ? 'No one joined the call'
          : reason.userMessage;
      messenger?.showSnackBar(SnackBar(content: Text(message)));
    });

    final statusLabel = callAsync.when(
      data: (c) =>
          c?.status == TeamCallStatus.ringing ? 'Ringing…' : 'Calling…',
      loading: () => 'Ringing…',
      error: (_, _) => CallUserMessages.callListenLost,
    );

    final title = widget.call.displayTitleForCaller();
    final controller = ref.watch(callSessionControllerProvider);
    final engine = controller.engine;
    final local = _localIdentity();
    final showLocalPreview =
        widget.call.mediaType == CallMediaType.video &&
        _previewStarted &&
        controller.videoEnabled &&
        engine is AgoraCallEngineImpl &&
        engine.rtcEngine != null;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _clearOccupation();
      },
      child: Scaffold(
      body: CallScreenBody(
        backgroundColor: theme.colorScheme.surface,
        top: const SizedBox.shrink(),
        center: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (showLocalPreview)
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
              CallParticipantAvatar(
                displayName: widget.call.mediaType == CallMediaType.video
                    ? local.name
                    : title,
                imageUrl: widget.call.mediaType == CallMediaType.video
                    ? local.avatarUrl
                    : widget.call.remoteAvatarUrlFor(widget.localFirebaseUid),
                radius: 72,
              ),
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
            if (_previewError != null) ...[
              const SizedBox(height: 8),
              Text(
                _previewError!,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyCompact.copyWith(
                  color: AppColors.error,
                ),
              ),
            ],
          ],
        ),
        bottom: CallBottomControlsBar(
          actions: [
            CallControlButtonSpec(
              icon: controller.muted
                  ? Icons.mic_off_rounded
                  : Icons.mic_rounded,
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
                onTap: () async {
                  await controller.toggleVideo();
                  if (mounted) setState(() {});
                },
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
    ),
    );
  }

  Future<void> _dismissForListenError() async {
    if (_closing || !mounted) return;
    _closing = true;
    await _ringtoneService.stop();
    _clearOccupation();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    _popOnce();
    messenger?.showSnackBar(
      const SnackBar(content: Text(CallUserMessages.callListenLost)),
    );
  }

  Future<void> _cancelCall() async {
    if (_closing) return;
    _closing = true;
    final messenger = ScaffoldMessenger.maybeOf(context);
    await _ringtoneService.stop();
    try {
      await ref
          .read(teamCallRepositoryProvider)
          .endCall(call: widget.call, terminalStatus: TeamCallStatus.ended);
    } catch (e) {
      debugPrint('Outgoing cancel write failed (hidden raw): $e');
      _clearOccupation();
      if (messenger != null) {
        // Messenger captured before await — do not touch BuildContext here.
        messenger
          ..removeCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              content: Text(
                CallUserMessages.cancelFailed,
                style: AppTextStyles.bodyCompact.copyWith(
                  color: AppColors.onError,
                ),
              ),
            ),
          );
      } else if (mounted) {
        showAppError(context, e, message: CallUserMessages.cancelFailed);
      }
      _popOnce();
      return;
    }
    _clearOccupation();
    _popOnce();
  }
}
