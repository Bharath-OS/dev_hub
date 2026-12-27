import 'dart:async';

import 'package:dev_hub/features/calls/domain/call_lifecycle.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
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

  ActiveCallKey get _callKey => ActiveCallKey(
    workspaceId: widget.call.workspaceId,
    teamId: widget.call.teamId,
    callId: widget.call.id,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(callUiOccupationProvider.notifier).occupy(widget.call.id);
      ref.read(callRingtoneServiceProvider).playIncomingRingtone();
    });
  }

  void _clearOccupation() {
    ref.read(callUiOccupationProvider.notifier).clearIf(widget.call.id);
  }

  Future<void> _dismissForRemote(CallEndReason reason) async {
    if (_closing || !mounted) return;
    _closing = true;
    await ref.read(callRingtoneServiceProvider).stop();
    _clearOccupation();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    context.pop();
    messenger?.showSnackBar(SnackBar(content: Text(reason.userMessage)));
  }

  @override
  void dispose() {
    unawaited(ref.read(callRingtoneServiceProvider).stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(activeTeamCallProvider(_callKey));
    ref.listen(activeTeamCallProvider(_callKey), (prev, next) {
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

    return Scaffold(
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
    );
  }

  Future<void> _respond(TeamCallStatus status) async {
    if (_closing) return;
    _closing = true;
    await ref.read(callRingtoneServiceProvider).stop();
    await ref
        .read(teamCallRepositoryProvider)
        .respondToCall(
          call: widget.call,
          response: status,
          localFirebaseUid: widget.localFirebaseUid,
        );
    _clearOccupation();
    if (mounted) context.pop();
  }

  Future<void> _accept() async {
    if (_closing) return;
    _closing = true;
    await ref.read(callRingtoneServiceProvider).stop();
    await ref
        .read(teamCallRepositoryProvider)
        .respondToCall(
          call: widget.call,
          response: TeamCallStatus.accepted,
          localFirebaseUid: widget.localFirebaseUid,
        );
    if (!mounted) return;
    // Keep occupation — in-call screen owns the same call id.
    context.openActiveCall(
      call: widget.call.copyWith(status: TeamCallStatus.accepted),
      localFirebaseUid: widget.localFirebaseUid,
    );
  }
}
