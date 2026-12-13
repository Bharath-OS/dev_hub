import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/features/notifications/data/notification_deep_link_resolver.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/presentation/pages/team_chat_screen.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class TeamChatRoutePage extends ConsumerStatefulWidget {
  final String workspaceId;
  final String teamId;

  const TeamChatRoutePage({
    super.key,
    required this.workspaceId,
    required this.teamId,
  });

  @override
  ConsumerState<TeamChatRoutePage> createState() => _TeamChatRoutePageState();
}

class _TeamChatRoutePageState extends ConsumerState<TeamChatRoutePage> {
  Future<(WorkspaceEntity?, TeamEntity?)>? _loadFuture;

  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    if (extra is TeamChatRouteExtra &&
        extra.team != null &&
        extra.workspace != null) {
      return TeamChatScreen(team: extra.team!, workspace: extra.workspace);
    }

    final resolver = ref.read(notificationDeepLinkResolverProvider);
    _loadFuture ??= () async {
      final workspace = await resolver.loadWorkspace(widget.workspaceId);
      final team = await resolver.loadTeam(
        workspaceId: widget.workspaceId,
        teamId: widget.teamId,
      );
      return (workspace, team);
    }();
    return FutureBuilder(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final results = snapshot.data;
        if (results == null || results.$1 == null || results.$2 == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Chat is unavailable.')),
          );
        }
        return TeamChatScreen(
          team: results.$2!,
          workspace: results.$1,
        );
      },
    );
  }
}