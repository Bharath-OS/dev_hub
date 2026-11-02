import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/features/task_management/presentation/create_task_bottom_sheet.dart';
import 'package:dev_hub/features/task_management/presentation/team_tasks_screen.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/presentation/pages/team_chat_screen.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TeamDetailScreen extends ConsumerStatefulWidget {
  final TeamEntity team;

  const TeamDetailScreen({super.key, required this.team});

  @override
  ConsumerState<TeamDetailScreen> createState() => _TeamDetailScreenState();
}

class _TeamDetailScreenState extends ConsumerState<TeamDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTeamTasks();
    });
  }

  String get _tasksKey => teamTasksKey(
    workspaceId: widget.team.workspaceId,
    teamId: widget.team.id.toString(),
  );

  String get _owner => widget.team.orgName;

  String get _repo => widget.team.githubRepoName.isNotEmpty
      ? widget.team.githubRepoName
      : widget.team.githubRepoFullName.split('/').last;

  void _loadTeamTasks() {
    ref
        .read(tasksProvider(_tasksKey).notifier)
        .loadTasks(owner: _owner, repo: _repo);
  }

  void _openCreateTaskSheet() {
    CustomBottomSheet.show(
      context: context,
      child: CreateTaskBottomSheet(team: widget.team),
    );
  }

  void _openTasksScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TeamTasksScreen(team: widget.team)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasksState = ref.watch(tasksProvider(_tasksKey));

    return TeamChatScreen(
      team: widget.team,
      onTasksTap: _openTasksScreen,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateTaskSheet,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        icon: const Icon(Icons.add_task_rounded),
        label: Text(
          tasksState.isLoading
              ? 'Loading...'
              : 'Create Task (${tasksState.tasks.length})',
        ),
      ),
    );
  }
}
