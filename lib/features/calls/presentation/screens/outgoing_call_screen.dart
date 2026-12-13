import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/screens/in_call_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Material 3 outgoing / ringing UI for the caller.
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
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => InCallScreen(
              call: call,
              localFirebaseUid: widget.localFirebaseUid,
            ),
          ),
        );
      } else if (call.status == TeamCallStatus.declined && mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Call declined')),
        );
      } else if (call.status == TeamCallStatus.missed && mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No answer')),
        );
      }
    });

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              const Spacer(),
              CircleAvatar(
                radius: 52,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(
                  widget.call.mediaType == CallMediaType.video
                      ? Icons.videocam_rounded
                      : Icons.call_rounded,
                  size: 40,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                widget.call.calleeName,
                style: AppTextStyles.title.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                callAsync.when(
                  data: (c) =>
                      c?.status == TeamCallStatus.ringing ? 'Ringing…' : 'Calling…',
                  loading: () => 'Ringing…',
                  error: (_, __) => 'Ringing…',
                ),
                style: AppTextStyles.body.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Semantics(
                button: true,
                label: 'End call',
                child: FloatingActionButton.large(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                  onPressed: _cancelCall,
                  child: const Icon(Icons.call_end_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _cancelCall() async {
    final repo = ref.read(teamCallRepositoryProvider);
    await repo.endCall(
      call: widget.call,
      terminalStatus: TeamCallStatus.ended,
    );
    if (mounted) Navigator.of(context).pop();
  }
}