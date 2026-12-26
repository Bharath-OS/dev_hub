import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/task_management/presentation/team_tasks_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class TeamTasksRoutePage extends StatelessWidget {
  final String workspaceId;
  final String teamId;

  const TeamTasksRoutePage({
    super.key,
    required this.workspaceId,
    required this.teamId,
  });

  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    if (extra is TeamScopedRouteExtra) {
      final auth = context.read<AuthBloc>().state;
      final username = auth is AuthenticatedState
          ? auth.user.githubUsername
          : '';
      return TeamTasksScreen(
        team: extra.team,
        githubUsername: username,
        initialBoardView: extra.initialBoardView,
      );
    }
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: Text('Team tasks unavailable.')),
    );
  }
}
