import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/calls/presentation/providers/call_providers.dart';
import 'package:dev_hub/features/calls/presentation/screens/calls_tab_screen.dart';
import 'package:dev_hub/features/teams_management/params/team_params.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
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

    setState(() => _loadingTeams = true);

    final getTeams = ref.read(getTeamsUseCaseProvider);
    final keys = <TeamCallHistoryKey>[];
    final labels = <String, String>{};

    for (final ws in wsState.workspaces) {
      final result = await getTeams(
        TeamParams(
          workspaceId: ws.id,
          memberId: githubId,
          memberUsername: _githubUsername,
        ),
      );
      await result.fold((_) async {}, (stream) async {
        try {
          final teams = await stream.first.timeout(
            const Duration(seconds: 8),
            onTimeout: () => [],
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
        } catch (_) {}
      });
    }

    if (!mounted) return;
    setState(() {
      _teamKeys = keys;
      _teamLabels = labels;
      _loadingTeams = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return const CallsMobileOnlyPlaceholder();
    }
    return BlocListener<WorkspaceBloc, WorkspaceState>(
      listenWhen: (prev, next) => next is WorkspaceDisplayState,
      listener: (_, _) => _reloadTeams(),
      child: CallsTabScreen(
        participantUid: _participantUid ?? '',
        teamHistoryKeys: _loadingTeams && _teamKeys.isEmpty
            ? const []
            : _teamKeys,
        teamLabels: _teamLabels,
      ),
    );
  }
}
