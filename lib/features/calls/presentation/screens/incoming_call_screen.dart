import 'dart:async';

import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(callRingtoneServiceProvider).playIncomingRingtone();
    });
  }

  @override
  void dispose() {
    unawaited(ref.read(callRingtoneServiceProvider).stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
    await ref.read(callRingtoneServiceProvider).stop();
    try {
      await ref
          .read(teamCallRepositoryProvider)
          .respondToCall(
            call: widget.call,
            response: status,
            localFirebaseUid: widget.localFirebaseUid,
          );
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        showAppError(context, e, message: 'Could not update the call');
        context.pop();
      }
    }
  }

  Future<void> _accept() async {
    await ref.read(callRingtoneServiceProvider).stop();
    try {
      await ref
          .read(teamCallRepositoryProvider)
          .respondToCall(
            call: widget.call,
            response: TeamCallStatus.accepted,
            localFirebaseUid: widget.localFirebaseUid,
          );
      if (!mounted) return;
      context.openActiveCall(
        call: widget.call.copyWith(status: TeamCallStatus.accepted),
        localFirebaseUid: widget.localFirebaseUid,
      );
    } catch (e) {
      if (mounted) {
        showAppError(context, e, message: 'Could not accept the call');
      }
    }
  }
}
