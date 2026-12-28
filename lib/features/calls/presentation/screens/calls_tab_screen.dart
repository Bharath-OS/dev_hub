import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/core/routing/app_route_paths.dart';
import 'package:dev_hub/features/calls/domain/call_user_messages.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/widgets/call_history_list_tile.dart';
import 'package:dev_hub/features/calls/presentation/widgets/team_call_entry_actions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Global Calls tab — aggregated history across the user's teams.
class CallsTabScreen extends ConsumerWidget {
  final String participantUid;
  final List<TeamCallHistoryKey> teamHistoryKeys;
  final Map<String, String> teamLabels;

  const CallsTabScreen({
    super.key,
    required this.participantUid,
    required this.teamHistoryKeys,
    this.teamLabels = const {},
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final format = DateFormat.MMMd().add_jm();

    if (participantUid.isEmpty) {
      return _message(theme, 'Sign in to see your call history.');
    }

    if (teamHistoryKeys.isEmpty) {
      return _message(theme, 'Loading your teams…', loading: true);
    }

    final history = ref.watch(
      userAggregatedCallHistoryProvider(
        UserAggregatedCallHistoryKey(
          participantUid: participantUid,
          teamKeys: teamHistoryKeys,
        ),
      ),
    );

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Calls',
                      style: AppTextStyles.title.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  TeamCallEntryActions(
                    onVoiceCall: () => _openTeamsToStartCall(context),
                    onVideoCall: () => _openTeamsToStartCall(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: history.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _inlineMessage(
                  theme,
                  CallUserMessages.callHistoryFailed,
                  onRetry: () {
                    ref.invalidate(
                      userAggregatedCallHistoryProvider(
                        UserAggregatedCallHistoryKey(
                          participantUid: participantUid,
                          teamKeys: teamHistoryKeys,
                        ),
                      ),
                    );
                  },
                ),
                data: (calls) {
                  if (calls.isEmpty) {
                    return _inlineMessage(
                      theme,
                      'No calls yet',
                      detail:
                          'Start a voice or video call from a team chat. Your recent calls will show up here.',
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(
                        userAggregatedCallHistoryProvider(
                          UserAggregatedCallHistoryKey(
                            participantUid: participantUid,
                            teamKeys: teamHistoryKeys,
                          ),
                        ),
                      );
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      itemCount: calls.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final call = calls[index];
                        final teamKey = '${call.workspaceId}|${call.teamId}';
                        return CallHistoryListTile(
                          call: call,
                          selfUid: participantUid,
                          timeFormat: format,
                          teamLabel: teamLabels[teamKey],
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openTeamsToStartCall(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Open a team chat to start a voice or video call.'),
      ),
    );
    context.go(AppRoutePaths.homeWorkspaces);
  }

  Widget _message(
    ThemeData theme,
    String title, {
    String? detail,
    bool loading = false,
  }) {
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: _inlineMessage(theme, title, detail: detail, loading: loading),
    );
  }

  Widget _inlineMessage(
    ThemeData theme,
    String title, {
    String? detail,
    bool loading = false,
    VoidCallback? onRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.md),
                child: CircularProgressIndicator(),
              )
            else
              Icon(
                Icons.call_outlined,
                size: 48,
                color: theme.colorScheme.outline,
              ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.title.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton.tonal(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}
