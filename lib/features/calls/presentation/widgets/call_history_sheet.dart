import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/calls/domain/call_user_messages.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/widgets/call_history_list_tile.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class CallHistorySheet extends ConsumerWidget {
  final String workspaceId;
  final String teamId;
  final String participantUid;

  const CallHistorySheet({
    super.key,
    required this.workspaceId,
    required this.teamId,
    required this.participantUid,
  });

  static Future<void> show(
    BuildContext context, {
    required String workspaceId,
    required String teamId,
    required String participantUid,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => CallHistorySheet(
        workspaceId: workspaceId,
        teamId: teamId,
        participantUid: participantUid,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final history = ref.watch(
      callHistoryProvider(
        TeamCallHistoryKey(
          workspaceId: workspaceId,
          teamId: teamId,
          participantUid: participantUid,
        ),
      ),
    );
    final format = DateFormat.MMMd().add_jm();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Call history',
              style: AppTextStyles.title.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            history.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      CallUserMessages.callHistoryFailed,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton.tonal(
                      onPressed: () {
                        ref.invalidate(
                          callHistoryProvider(
                            TeamCallHistoryKey(
                              workspaceId: workspaceId,
                              teamId: teamId,
                              participantUid: participantUid,
                            ),
                          ),
                        );
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: (calls) {
                if (calls.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      kIsWeb
                          ? 'No calls yet. Calls are available in the mobile app.'
                          : 'No calls yet. Start a voice or video call from the chat header.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                return Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: calls.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final call = calls[index];
                      return CallHistoryListTile(
                        call: call,
                        selfUid: participantUid,
                        timeFormat: format,
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
