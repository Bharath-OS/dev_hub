import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/domain/call_user_messages.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/screens/calls_tab_screen.dart';
import 'package:dev_hub/features/teams_management/params/team_params.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/current_organization_workspaces.dart';
import 'package:dev_hub/features/workspace/presentation/providers/workspace_card_stats_provider.dart';
import 'package:dev_hub/features/calls/presentation/widgets/calls_mobile_only_placeholder.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Resolves team keys from workspaces, then shows [CallsTabScreen].
class CallsTabHost extends ConsumerStatefulWidget {
  const CallsTabHost({super.key});

  @override
  ConsumerState<CallsTabHost> createState() => _CallsTabHostState();
}

class _CallsTabHostState extends ConsumerState<CallsTabHost> {
  List<TeamCallHistoryKey> _teamKeys = const [];
  Map<String, String> _teamLabels = const {};
  bool _loadingTeams = false;
  bool _teamsLoadFailed = false;
  bool _teamsPartialFailure = false;

  String? get _participantUid {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) return auth.user.id;
    return null;
  }

  String? get _githubId {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) return auth.user.githubId.toString();
    return null;
  }

  String? get _githubUsername {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthenticatedState) return auth.user.githubUsername;
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reloadTeams());
  }

  Future<void> _reloadTeams() async {
    if (_loadingTeams) return;
    final uid = _participantUid;
    if (uid == null || uid.isEmpty) return;

    final wsState = context.read<WorkspaceBloc>().state;
    if (wsState is! WorkspaceDisplayState) return;

    final githubId = _githubId;
    if (githubId == null || githubId.isEmpty) return;

    setState(() {
      _loadingTeams = true;
      _teamsLoadFailed = false;
      _teamsPartialFailure = false;
    });

    final getTeams = ref.read(getTeamsUseCaseProvider);
    final keys = <TeamCallHistoryKey>[];
    final labels = <String, String>{};
    var anyFailure = false;

    final auth = context.read<AuthBloc>().state;
    final user = auth is AuthenticatedState ? auth.user : null;
    final orgWorkspaces = workspacesForCurrentOrganization(
      workspaces: wsState.workspaces,
      currentOrganizationId: user?.currentOrganizationId,
      currentOrganizationLogin: user?.currentOrganizationLogin,
    );

    for (final ws in orgWorkspaces) {
      final result = await getTeams(
        TeamParams(
          workspaceId: ws.id,
          memberId: githubId,
          memberUsername: _githubUsername,
        ),
      );
      await result.fold(
        (failure) async {
          debugPrint('Calls tab teams load failed (hidden raw): $failure');
          anyFailure = true;
        },
        (stream) async {
          try {
            final teams = await stream.first.timeout(
              const Duration(seconds: 8),
            );
            for (final team in teams) {
              final teamId = team.id.toString();
              keys.add(
                TeamCallHistoryKey(
                  workspaceId: ws.id,
                  teamId: teamId,
                  participantUid: uid,
                ),
              );
              labels['${ws.id}|$teamId'] = '${ws.name} · ${team.name}';
            }
          } catch (e) {
            debugPrint('Calls tab teams stream failed (hidden raw): $e');
            anyFailure = true;
          }
        },
      );
    }

    if (!mounted) return;
    setState(() {
      _teamKeys = keys;
      _teamLabels = labels;
      _loadingTeams = false;
      // Full-screen error only when we got nothing useful.
      _teamsLoadFailed = anyFailure && keys.isEmpty;
      // Non-blocking banner when some workspaces failed but others loaded.
      _teamsPartialFailure = anyFailure && keys.isNotEmpty;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return const CallsMobileOnlyPlaceholder();
    }
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (prev, next) {
        final prevUser = prev is AuthenticatedState ? prev.user : null;
        final nextUser = next is AuthenticatedState ? next.user : null;
        return prevUser?.currentOrganizationId !=
                nextUser?.currentOrganizationId ||
            prevUser?.currentOrganizationLogin !=
                nextUser?.currentOrganizationLogin;
      },
      listener: (_, _) => _reloadTeams(),
      child: BlocListener<WorkspaceBloc, WorkspaceState>(
        listenWhen: (prev, next) => next is WorkspaceDisplayState,
        listener: (_, _) => _reloadTeams(),
        child: _teamsLoadFailed
            ? _TeamsLoadError(onRetry: _reloadTeams)
            : Column(
                children: [
                  if (_teamsPartialFailure)
                    _TeamsPartialFailureBanner(onRetry: _reloadTeams),
                  Expanded(
                    child: CallsTabScreen(
                      participantUid: _participantUid ?? '',
                      teamHistoryKeys: _loadingTeams && _teamKeys.isEmpty
                          ? const []
                          : _teamKeys,
                      teamLabels: _teamLabels,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _TeamsPartialFailureBanner extends StatelessWidget {
  const _TeamsPartialFailureBanner({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.errorContainerOf(context),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  CallUserMessages.teamsPartialLoadFailed,
                  style: AppTextStyles.bodyCompact.copyWith(
                    color: AppColors.onErrorContainerOf(context),
                  ),
                ),
              ),
              TextButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamsLoadError extends StatelessWidget {
  const _TeamsLoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              CallUserMessages.teamsLoadFailed,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
