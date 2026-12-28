import 'dart:async';

import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:dev_hub/features/calls/domain/call_constants.dart';
import 'package:dev_hub/features/calls/domain/call_lifecycle.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/call_user_messages.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/widgets/call_layout_widgets.dart';
import 'package:dev_hub/core/routing/app_navigation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class IncomingCallScreen extends ConsumerStatefulWidget {
  final TeamCallEntity call;
  final String localFirebaseUid;

  const IncomingCallScreen({
    super.key,
    required this.call,
    required this.localFirebaseUid,
  });

  @override
  ConsumerState<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends ConsumerState<IncomingCallScreen> {
  bool _closing = false;
  bool _keepOccupationOnDispose = false;
  Timer? _ringTimeout;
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
      // May already be occupied by push/host — occupy is idempotent for same id.
      _occupation!.occupy(widget.call.id);
      ref.read(callRingtoneServiceProvider).playIncomingRingtone();
      _armRingTimeout();
    });
  }

  void _armRingTimeout() {
    _ringTimeout?.cancel();
    final elapsed = DateTime.now().difference(widget.call.createdAt);
    final remaining = CallConstants.ringingTimeout - elapsed;
    final delay = remaining.isNegative ? Duration.zero : remaining;
    _ringTimeout = Timer(delay, () => unawaited(_onRingTimeout()));
  }

  Future<void> _onRingTimeout() async {
    if (_closing || !mounted) return;
    _closing = true;
    await ref.read(callRingtoneServiceProvider).stop();
    var writeFailed = false;
    try {
      await ref
          .read(teamCallRepositoryProvider)
          .endCall(call: widget.call, terminalStatus: TeamCallStatus.missed);
    } catch (_) {
      writeFailed = true;
    }
    _clearOccupation();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    _popOnce();
    if (messenger != null) {
      showAppFeedback(
        context,
        writeFailed
            ? CallUserMessages.timeoutWriteFailed
            : CallEndReason.missed.userMessage,
        kind: AppSnackKind.error,
        messenger: messenger,
      );
    }
  }

  void _clearOccupation() {
    _occupation?.clearIf(widget.call.id);
  }

  void _popOnce() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) router.pop();
      return;
    }
    final nav = Navigator.maybeOf(context);
    if (nav != null && nav.canPop()) nav.pop();
  }

  Future<void> _dismissForRemote(CallEndReason reason) async {
    if (_closing || !mounted) return;
    _closing = true;
    _ringTimeout?.cancel();
    await ref.read(callRingtoneServiceProvider).stop();
    _clearOccupation();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    _popOnce();
    if (messenger != null) {
      showAppFeedback(
        context,
        reason.userMessage,
        kind: AppSnackKind.info,
        messenger: messenger,
      );
    }
  }

  Future<void> _dismissForListenError() async {
    if (_closing || !mounted) return;
    _closing = true;
    _ringTimeout?.cancel();
    await ref.read(callRingtoneServiceProvider).stop();
    _clearOccupation();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    _popOnce();
    if (messenger != null) {
      showAppFeedback(
        context,
        CallUserMessages.callListenLost,
        kind: AppSnackKind.error,
        messenger: messenger,
      );
    }
  }

  Future<void> _recoverFromRespondFailure(Object error) async {
    if (!mounted) return;
    _closing = false;
    await ref.read(callRingtoneServiceProvider).playIncomingRingtone();
    // Keep / restart ringing timeout so the call still times out after failure.
    _armRingTimeout();
    if (!mounted) return;
    debugPrint('Respond failed (hidden raw): $error');
    showAppError(context, error, message: CallUserMessages.respondFailed);
  }

  @override
  void dispose() {
    _ringTimeout?.cancel();
    if (!_keepOccupationOnDispose) {
      _clearOccupation();
    }
    unawaited(ref.read(callRingtoneServiceProvider).stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(activeTeamCallProvider(_callKey));
    ref.listen(activeTeamCallProvider(_callKey), (prev, next) {
      if (next.hasError) {
        if (_closing) return;
        if (prev?.hasError ?? false) return;
        unawaited(_dismissForListenError());
        return;
      }
      final call = next.asData?.value;
      if (call == null) return;
      final reason = CallLifecycle.reasonForRemoteStatus(call.status);
      if (reason == null) return;
      unawaited(_dismissForRemote(reason));
    });

    final theme = Theme.of(context);
    final mediaLabel = widget.call.mediaType == CallMediaType.video
        ? 'video'
        : 'voice';
    final caller = widget.call.displayTitleForCallee();

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _clearOccupation();
      },
      child: Scaffold(
        body: CallScreenBody(
          backgroundColor: theme.colorScheme.inverseSurface,
          top: const SizedBox.shrink(),
          center: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'Incoming $mediaLabel call',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onInverseSurface.withValues(
                    alpha: 0.85,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              CallCenteredHeader(
                title: caller,
                subtitle: widget.call.isGroupCall
                    ? 'Group call · ${widget.call.teamDisplayName ?? 'Team'}'
                    : 'Ringing…',
                avatar: CallParticipantAvatar(
                  displayName: caller,
                  imageUrl: widget.call.callerAvatarUrl,
                  radius: 72,
                  backgroundColor: theme.colorScheme.primaryContainer,
                ),
              ),
            ],
          ),
          bottom: CallBottomControlsBar(
            actions: [
              CallControlButtonSpec(
                icon: Icons.call_end_rounded,
                label: 'Decline',
                emphasized: true,
                onTap: () => _respond(TeamCallStatus.declined),
              ),
              CallControlButtonSpec(
                icon: Icons.call_rounded,
                label: 'Accept',
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                onTap: _accept,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _respond(TeamCallStatus status) async {
    if (_closing) return;
    _closing = true;
    _ringTimeout?.cancel();
    await ref.read(callRingtoneServiceProvider).stop();
    try {
      await ref
          .read(teamCallRepositoryProvider)
          .respondToCall(
            call: widget.call,
            response: status,
            localFirebaseUid: widget.localFirebaseUid,
          );
    } catch (e) {
      await _recoverFromRespondFailure(e);
      return;
    }
    _clearOccupation();
    if (mounted) _popOnce();
  }

  Future<void> _accept() async {
    if (_closing) return;
    _closing = true;
    _ringTimeout?.cancel();
    await ref.read(callRingtoneServiceProvider).stop();
    try {
      await ref
          .read(teamCallRepositoryProvider)
          .respondToCall(
            call: widget.call,
            response: TeamCallStatus.accepted,
            localFirebaseUid: widget.localFirebaseUid,
          );
    } catch (e) {
      await _recoverFromRespondFailure(e);
      return;
    }
    if (!mounted) return;
    // Keep occupation — in-call screen owns the same call id.
    _keepOccupationOnDispose = true;
    context.openActiveCall(
      call: widget.call.copyWith(status: TeamCallStatus.accepted),
      localFirebaseUid: widget.localFirebaseUid,
    );
  }
}
