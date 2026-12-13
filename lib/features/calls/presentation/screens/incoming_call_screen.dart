import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/screens/in_call_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class IncomingCallScreen extends ConsumerWidget {
  final TeamCallEntity call;
  final String localFirebaseUid;

  const IncomingCallScreen({
    super.key,
    required this.call,
    required this.localFirebaseUid,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.inverseSurface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              const Spacer(),
              Text(
                'Incoming ${call.mediaType == CallMediaType.video ? 'video' : 'voice'} call',
                style: AppTextStyles.caption.copyWith(
                  color: theme.colorScheme.onInverseSurface.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                call.callerName,
                textAlign: TextAlign.center,
                style: AppTextStyles.display.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onInverseSurface,
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _RoundAction(
                    label: 'Decline',
                    icon: Icons.call_end_rounded,
                    color: theme.colorScheme.error,
                    onPressed: () => _respond(
                      context,
                      ref,
                      TeamCallStatus.declined,
                    ),
                  ),
                  _RoundAction(
                    label: 'Accept',
                    icon: Icons.call_rounded,
                    color: theme.colorScheme.primary,
                    onPressed: () => _accept(context, ref),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _respond(
    BuildContext context,
    WidgetRef ref,
    TeamCallStatus status,
  ) async {
    await ref.read(teamCallRepositoryProvider).respondToCall(
          call: call,
          response: status,
        );
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _accept(BuildContext context, WidgetRef ref) async {
    await ref.read(teamCallRepositoryProvider).respondToCall(
          call: call,
          response: TeamCallStatus.accepted,
        );
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => InCallScreen(
          call: call.copyWith(status: TeamCallStatus.accepted),
          localFirebaseUid: localFirebaseUid,
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  const _RoundAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Semantics(
          button: true,
          label: label,
          child: Material(
            color: color,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: SizedBox(
                width: 72,
                height: 72,
                child: Icon(icon, color: Colors.white, size: 32),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}