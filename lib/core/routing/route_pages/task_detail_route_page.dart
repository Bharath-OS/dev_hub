import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/task_detail_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class TaskDetailRoutePage extends ConsumerWidget {
  final String workspaceId;
  final String teamId;
  final String taskId;

  const TaskDetailRoutePage({
    super.key,
    required this.workspaceId,
    required this.teamId,
    required this.taskId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final extra = GoRouterState.of(context).extra;
    if (extra is TaskDetailRouteExtra) {
      return TaskDetailScreen(
        team: extra.team,
        task: extra.task,
        githubUsername: extra.githubUsername,
      );
    }

    final auth = context.read<AuthBloc>().state;
    final user = auth is AuthenticatedState ? auth.user : null;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Sign in required.')));
    }

  final resolver = ref.read(notificationDeepLinkResolverProvider);
    return FutureBuilder<(TeamEntity?, TasksEntity?)>(
      future: () async {
        final team =
            await resolver.loadTeam(workspaceId: workspaceId, teamId: teamId);
        final task = await resolver.loadTask(
          workspaceId: workspaceId,
          teamId: teamId,
          taskId: taskId,
        );
        return (team, task);
      }(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final team = snapshot.data?.$1;
        final task = snapshot.data?.$2;
        if (team == null || task == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Task not found.')),
          );
        }
        return TaskDetailScreen(
          team: team,
          task: task,
          githubUsername: user.githubUsername,
        );
      },
    );
  }
}