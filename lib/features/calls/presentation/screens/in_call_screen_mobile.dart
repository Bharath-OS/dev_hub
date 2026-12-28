import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:dev_hub/core/config/agora_config.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/data/agora_call_engine_impl.dart';
import 'package:dev_hub/features/calls/domain/agora_uid.dart';
import 'package:dev_hub/features/calls/domain/call_constants.dart';
import 'package:dev_hub/features/calls/domain/call_engine.dart';
import 'package:dev_hub/features/calls/domain/call_lifecycle.dart';
import 'package:dev_hub/features/calls/domain/call_session_controller.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/call_user_messages.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/domain/in_call_join_guard.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/widgets/call_layout_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class InCallScreen extends ConsumerStatefulWidget {
  final TeamCallEntity call;
  final String localFirebaseUid;

  const InCallScreen({
    super.key,
    required this.call,
    required this.localFirebaseUid,
  });

  @override
  ConsumerState<InCallScreen> createState() => _InCallScreenState();
}

class _InCallScreenState extends ConsumerState<InCallScreen> {
  Timer? _timer;
  Timer? _dropRejoinTimer;
  Duration _elapsed = Duration.zero;
  String? _error;
  bool _joining = true;
  bool _tearingDown = false;
  final InCallJoinGuard _joinGuard = InCallJoinGuard();
  StreamSubscription<int?>? _remoteUidSub;
  StreamSubscription<CallRemoteOfflineEvent>? _remoteOfflineSub;
  bool _sawRemoteUser = false;
  CallUiOccupationNotifier? _occupation;

  ActiveCallKey get _callKey => ActiveCallKey(
    workspaceId: widget.call.workspaceId,
    teamId: widget.call.teamId,
    callId: widget.call.id,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _occupation = ref.read(callUiOccupationProvider.notifier);
      _occupation!.occupy(widget.call.id);
      _joinRtc();
      _listenRemoteUid();
    });
  }

  void _listenRemoteUid() {
    final engine = ref.read(callSessionControllerProvider).engine;
    _remoteUidSub = engine.remoteUid.listen((uid) {
      if (uid != null) {
        _sawRemoteUser = true;
        _dropRejoinTimer?.cancel();
        _dropRejoinTimer = null;
      }
    });
    _remoteOfflineSub = engine.remoteOffline.listen(_onRemoteOffline);
  }

  void _onRemoteOffline(CallRemoteOfflineEvent event) {
    if (!_sawRemoteUser || _tearingDown) return;
    final callDoc = ref.read(activeTeamCallProvider(_callKey)).asData?.value;
    final callDocTerminal = callDoc != null && callDoc.status.isTerminal;
    final shouldEnd = CallLifecycle.shouldEndForEmptyRemotes(
      isGroupCall: widget.call.isGroupCall,
      remainingRemoteCount: event.remainingRemoteCount,
      callDocTerminal: callDocTerminal,
    );
    if (!shouldEnd) return;

    final grace = CallLifecycle.rejoinGraceForOffline(
      isGroupCall: widget.call.isGroupCall,
      dropped: event.dropped,
    );
    if (grace != null) {
      _dropRejoinTimer?.cancel();
      _dropRejoinTimer = Timer(
        CallConstants.remoteDropRejoinGrace,
        () {
          if (_tearingDown || !mounted) return;
          unawaited(_closeForRemote(CallEndReason.remoteLeftChannel));
        },
      );
      return;
    }
    unawaited(_closeForRemote(CallEndReason.remoteLeftChannel));
  }

  Future<void> _joinRtc() async {
    final tokenDatasource = ref.read(agoraTokenDatasourceProvider);
    final controller = ref.read(callSessionControllerProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);

    try {
      if (tokenDatasource.requiresConfiguredAppId && !AgoraConfig.isConfigured) {
        if (mounted) {
          setState(() {
            _error = CallUserMessages.agoraNotConfigured;
            _joining = false;
          });
        }
        return;
      }

      final rtcUid = agoraUidFromFirebaseAuth(widget.localFirebaseUid);
      final tokenResult = await tokenDatasource.fetchRtcToken(
        channelName: widget.call.channelName,
        uid: rtcUid,
      );
      // Prefer server-returned uid so client join always matches the token.
      final joinUid = tokenResult.uid;
      await controller.join(
        token: tokenResult.token,
        channelId: widget.call.channelName,
        uid: joinUid,
        mediaType: widget.call.mediaType,
        appId: tokenResult.appId.isNotEmpty
            ? tokenResult.appId
            : AgoraConfig.appId,
      );
      // End tapped while join was in flight — leave immediately.
      if (_joinGuard.shouldLeaveImmediatelyAfterJoin) {
        try {
          await controller.end();
        } catch (e) {
          debugPrint('Post-cancel leave failed (hidden raw): $e');
          if (messenger != null) {
            showAppFeedback(
              context,
              CallUserMessages.leaveFailed,
              kind: AppSnackKind.error,
              messenger: messenger,
            );
          } else if (mounted) {
            showAppError(
              context,
              e,
              message: CallUserMessages.leaveFailed,
            );
          }
        }
        return;
      }
      final startedAt = widget.call.answeredAt ?? DateTime.now();
      _elapsed = DateTime.now().difference(startedAt);
      if (_elapsed.isNegative) _elapsed = Duration.zero;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          _elapsed = DateTime.now().difference(startedAt);
          if (_elapsed.isNegative) _elapsed = Duration.zero;
        });
      });
    } catch (e) {
      debugPrint('Call join failed (hidden raw): $e');
      if (mounted &&
          !_joinGuard.joinCancelled &&
          _joinGuard.endAfterJoin == null &&
          !_joinGuard.listenLostAfterJoin) {
        setState(() => _error = CallUserMessages.joinFailure(e));
      }
    } finally {
      _joinGuard.markJoinFinished();
      if (mounted && _joining) setState(() => _joining = false);
      if (_joinGuard.shouldCloseForListenLost) {
        unawaited(_closeForListenLost());
      } else if (_joinGuard.shouldCloseForRemoteEnd) {
        final reason = _joinGuard.endAfterJoin;
        if (reason is CallEndReason) {
          unawaited(_closeForRemote(reason));
        }
      }
    }
  }

  Future<void> _closeForListenLost() async {
    if (_tearingDown || !mounted) return;
    _tearingDown = true;
    _timer?.cancel();
    _dropRejoinTimer?.cancel();
    final messenger = ScaffoldMessenger.maybeOf(context);
    await _remoteUidSub?.cancel();
    _remoteUidSub = null;
    await _remoteOfflineSub?.cancel();
    _remoteOfflineSub = null;

    final controller = ref.read(callSessionControllerProvider);
    _clearOccupation();
    if (!mounted) return;
    _popCallRoute();
    if (messenger != null) {
      showAppFeedback(
        context,
        CallUserMessages.callListenLost,
        kind: AppSnackKind.error,
        messenger: messenger,
      );
    }
    try {
      await controller.end();
    } catch (e) {
      debugPrint('Listen-lost leave failed (hidden raw): $e');
      if (messenger != null) {
        showAppFeedback(
          context,
          CallUserMessages.leaveFailed,
          kind: AppSnackKind.error,
          messenger: messenger,
        );
      }
    }
  }

  Future<void> _closeForRemote(CallEndReason reason) async {
    if (_tearingDown || !mounted) return;
    _tearingDown = true;
    _timer?.cancel();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final message = reason.userMessage;
    await _remoteUidSub?.cancel();
    _remoteUidSub = null;

    // Capture dependencies before pop — ref is unsafe after unmount.
    final controller = ref.read(callSessionControllerProvider);
    final repo = ref.read(teamCallRepositoryProvider);
    final duration = _elapsed.inSeconds;

    _clearOccupation();
    if (!mounted) return;
    // Pop first so the UI always closes even if teardown awaits hang.
    _popCallRoute();
    if (messenger != null) {
      showAppFeedback(
        context,
        message,
        kind: AppSnackKind.info,
        messenger: messenger,
      );
    }

    try {
      await controller.end();
    } catch (e) {
      debugPrint('Remote-end leave failed (hidden raw): $e');
      if (messenger != null) {
        showAppFeedback(
          context,
          CallUserMessages.leaveFailed,
          kind: AppSnackKind.error,
          messenger: messenger,
        );
      }
    }
    try {
      await repo.endCall(
        call: widget.call,
        terminalStatus: reason.terminalStatus,
        durationSeconds: duration > 0 ? duration : null,
      );
    } catch (e) {
      debugPrint('Remote-end write failed (hidden raw): $e');
      if (messenger != null) {
        showAppFeedback(
          context,
          CallUserMessages.respondFailed,
          kind: AppSnackKind.error,
          messenger: messenger,
        );
      }
    }
  }

  void _popCallRoute() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) router.pop();
      return;
    }
    final nav = Navigator.maybeOf(context);
    if (nav != null && nav.canPop()) {
      nav.pop();
    }
  }

  void _clearOccupation() {
    _occupation?.clearIf(widget.call.id);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _dropRejoinTimer?.cancel();
    _remoteUidSub?.cancel();
    _remoteOfflineSub?.cancel();
    _clearOccupation();
    super.dispose();
  }

  String _formatElapsed(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${d.inHours > 0 ? '${d.inHours}:' : ''}$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    // Watch keeps the subscription alive; listen reacts to terminal status.
    final remoteCall = ref
        .watch(activeTeamCallProvider(_callKey))
        .asData
        ?.value;
    ref.listen(activeTeamCallProvider(_callKey), (prev, next) {
      if (next.hasError) {
        if (_tearingDown) return;
        // Avoid spam if the provider keeps re-emitting the same error.
        if (prev?.hasError ?? false) return;
        if (!_joinGuard.joinFinished) {
          _joinGuard.markListenLostWhileJoining();
          return;
        }
        unawaited(_closeForListenLost());
        return;
      }
      final call = next.asData?.value;
      if (call == null) return;
      final reason = CallLifecycle.reasonForRemoteStatus(call.status);
      if (reason == null || _tearingDown) return;
      if (!_joinGuard.joinFinished) {
        _joinGuard.markRemoteEndWhileJoining(reason);
        return;
      }
      unawaited(_closeForRemote(reason));
    });
    final pendingReason = remoteCall == null
        ? null
        : CallLifecycle.reasonForRemoteStatus(remoteCall.status);
    if (pendingReason != null && !_tearingDown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_tearingDown && mounted) {
          if (!_joinGuard.joinFinished) {
            _joinGuard.markRemoteEndWhileJoining(pendingReason);
            return;
          }
          unawaited(_closeForRemote(pendingReason));
        }
      });
    }

    final controller = ref.watch(callSessionControllerProvider);
    final remoteName = widget.localFirebaseUid == widget.call.callerUid
        ? widget.call.calleeName
        : widget.call.callerName;
    final remoteAvatar = widget.call.remoteAvatarUrlFor(
      widget.localFirebaseUid,
    );
    final engine = controller.engine;
    final localAvatar = _localAvatarUrl();

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _clearOccupation();
      },
      child: Scaffold(
      backgroundColor: AppColors.black,
      body: SafeArea(
        child: Stack(
          children: [
            if (_error != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.wifi_off_rounded,
                        size: 48,
                        color: AppColors.callOnBackdropDim,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Connection problem',
                        style: AppTextStyles.title.copyWith(
                          color: AppColors.callOnBackdrop,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.callOnBackdropMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (_joining)
              const Center(child: CircularProgressIndicator())
            else
              _RemoteVideoPane(
                call: widget.call,
                remoteName: remoteName,
                remoteAvatarUrl: remoteAvatar,
                engine: engine,
              ),
            if (widget.call.mediaType == CallMediaType.video &&
                !_joining &&
                _error == null)
              Positioned(
                right: 16,
                top: 16,
                width: 108,
                height: 152,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child:
                      controller.videoEnabled &&
                          engine is AgoraCallEngineImpl &&
                          engine.rtcEngine != null
                      ? AgoraVideoView(
                          controller: VideoViewController(
                            rtcEngine: engine.rtcEngine!,
                            canvas: const VideoCanvas(uid: 0),
                          ),
                        )
                      : ColoredBox(
                          color: AppColors.callSurface,
                          child: Center(
                            child: CallParticipantAvatar(
                              displayName: _localDisplayName(),
                              imageUrl: localAvatar,
                              radius: 28,
                              backgroundColor: AppColors.callControlOverlay,
                            ),
                          ),
                        ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: 24,
              child: Column(
                children: [
                  Text(
                    remoteName,
                    style: AppTextStyles.title.copyWith(
                      color: AppColors.callOnBackdrop,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatElapsed(_elapsed),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.callOnBackdropMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _QualityChip(quality: controller.quality),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 28,
              child: _ControlsBar(
                controller: controller,
                mediaType: widget.call.mediaType,
                onEnd: _endCall,
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  String _localDisplayName() {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) {
      final user = auth.user;
      if (user.displayName.isNotEmpty) return user.displayName;
      if (user.githubUsername.isNotEmpty) return user.githubUsername;
    }
    return widget.localFirebaseUid == widget.call.callerUid
        ? widget.call.callerName
        : widget.call.calleeName;
  }

  String _localAvatarUrl() {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) {
      final url = auth.user.avatarUrl?.trim() ?? '';
      if (url.isNotEmpty) return url;
    }
    return widget.call.avatarUrlForUid(widget.localFirebaseUid);
  }

  Future<void> _endCall() async {
    if (_tearingDown) return;
    _tearingDown = true;
    _joinGuard.markJoinCancelled();
    _timer?.cancel();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final controller = ref.read(callSessionControllerProvider);
    final repo = ref.read(teamCallRepositoryProvider);
    final duration = _elapsed.inSeconds;
    await _remoteUidSub?.cancel();
    _remoteUidSub = null;

    _clearOccupation();
    if (mounted) _popCallRoute();

    try {
      await controller.end();
    } catch (e) {
      debugPrint('End leave failed (hidden raw): $e');
      if (messenger != null) {
        showAppFeedback(
          context,
          CallUserMessages.leaveFailed,
          kind: AppSnackKind.error,
          messenger: messenger,
        );
      }
    }
    try {
      await repo.endCall(
        call: widget.call,
        terminalStatus: TeamCallStatus.ended,
        durationSeconds: duration > 0 ? duration : null,
      );
    } catch (e) {
      debugPrint('End call write failed (hidden raw): $e');
      if (messenger != null) {
        showAppFeedback(
          context,
          CallUserMessages.respondFailed,
          kind: AppSnackKind.error,
          messenger: messenger,
        );
      }
    }
  }
}

class _RemoteVideoPane extends StatefulWidget {
  final TeamCallEntity call;
  final String remoteName;
  final String remoteAvatarUrl;
  final CallEngine engine;

  const _RemoteVideoPane({
    required this.call,
    required this.remoteName,
    required this.remoteAvatarUrl,
    required this.engine,
  });

  @override
  State<_RemoteVideoPane> createState() => _RemoteVideoPaneState();
}

class _RemoteVideoPaneState extends State<_RemoteVideoPane> {
  int? _remoteUid;
  StreamSubscription<int?>? _remoteSub;

  @override
  void initState() {
    super.initState();
    final agora = widget.engine;
    if (agora is AgoraCallEngineImpl) {
      _remoteUid = agora.latestRemoteUid;
    }
    _remoteSub = widget.engine.remoteUid.listen((uid) {
      if (mounted) setState(() => _remoteUid = uid);
    });
  }

  @override
  void dispose() {
    _remoteSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showRemoteVideo =
        widget.call.mediaType == CallMediaType.video && _remoteUid != null;
    final agora = widget.engine;
    if (showRemoteVideo &&
        agora is AgoraCallEngineImpl &&
        agora.rtcEngine != null) {
      return AgoraVideoView(
        controller: VideoViewController.remote(
          rtcEngine: agora.rtcEngine!,
          canvas: VideoCanvas(uid: _remoteUid!),
          connection: RtcConnection(channelId: widget.call.channelName),
        ),
      );
    }

    return ColoredBox(
      color: AppColors.callBackdrop,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CallParticipantAvatar(
              displayName: widget.remoteName,
              imageUrl: widget.remoteAvatarUrl,
              radius: 72,
              backgroundColor: AppColors.callControlOverlay,
            ),
            if (widget.call.isGroupCall) ...[
              const SizedBox(height: 16),
              Text(
                '${widget.call.effectiveInviteeUids.length} participants invited',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.callOnBackdropMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QualityChip extends StatelessWidget {
  final CallConnectionQuality quality;
  const _QualityChip({required this.quality});

  @override
  Widget build(BuildContext context) {
    final label = switch (quality) {
      CallConnectionQuality.excellent => 'Excellent connection',
      CallConnectionQuality.good => 'Good connection',
      CallConnectionQuality.poor => 'Weak connection',
      CallConnectionQuality.disconnected => 'Disconnected',
      _ => 'Connecting…',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.callControlOverlay,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: AppColors.callOnBackdropMuted,
        ),
      ),
    );
  }
}

class _ControlsBar extends StatelessWidget {
  final CallSessionController controller;
  final CallMediaType mediaType;
  final VoidCallback onEnd;

  const _ControlsBar({
    required this.controller,
    required this.mediaType,
    required this.onEnd,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _IconBtn(
          icon: controller.muted ? Icons.mic_off_rounded : Icons.mic_rounded,
          label: 'Mute',
          onTap: controller.toggleMute,
        ),
        if (mediaType == CallMediaType.video)
          _IconBtn(
            icon: controller.videoEnabled
                ? Icons.videocam_rounded
                : Icons.videocam_off_rounded,
            label: 'Camera',
            onTap: controller.toggleVideo,
          ),
        if (mediaType == CallMediaType.video)
          _IconBtn(
            icon: Icons.cameraswitch_rounded,
            label: 'Flip',
            onTap: () => controller.engine.switchCamera(),
          ),
        _IconBtn(
          icon: controller.speakerOn
              ? Icons.volume_up_rounded
              : Icons.hearing_rounded,
          label: 'Speaker',
          onTap: controller.toggleSpeaker,
        ),
        _IconBtn(
          icon: Icons.call_end_rounded,
          label: 'End',
          color: Theme.of(context).colorScheme.error,
          onTap: onEnd,
        ),
      ],
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _IconBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Column(
        children: [
          Material(
            color: color ?? AppColors.callControlIdle,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 56,
                height: 56,
                child: Icon(icon, color: AppColors.callOnBackdrop),
              ),
            ),
          ),
          const SizedBox(height: 4),
          // Keep label tappable for tests and accessibility.
          GestureDetector(
            onTap: onTap,
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.callOnBackdropMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
