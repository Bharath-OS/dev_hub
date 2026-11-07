import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/membership/domain/entity/member_entity.dart';
import 'package:dev_hub/features/membership/domain/usecases/get_workspace_members_usecase.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:dev_hub/features/task_management/providers/tasks_provider.dart';
import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/domain/usecases/get_teams_use_case.dart';
import 'package:dev_hub/features/teams_management/params/team_params.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

/// Override in [ProviderScope] from `main.dart`.
final getTeamsUseCaseProvider = Provider<GetTeamsUseCase>(
  (ref) => throw UnimplementedError('getTeamsUseCaseProvider not overridden'),
);

final getWorkspaceMembersUseCaseProvider = Provider<GetWorkspaceMembersUseCase>(
  (ref) => throw UnimplementedError(
    'getWorkspaceMembersUseCaseProvider not overridden',
  ),
);

class WorkspaceCardStats {
  final int teamCount;
  final int memberCount;
  final int taskCount;

  const WorkspaceCardStats({
    required this.teamCount,
    required this.memberCount,
    required this.taskCount,
  });
}

/// Live team / member / task totals for a workspace card.
///
/// Reads Teams + Members subcollections and sums Issues under each team so
/// stale denormalized fields (e.g. `number of teams`) do not show 0.
final workspaceCardStatsProvider =
    FutureProvider.autoDispose.family<WorkspaceCardStats, TeamParams>((
  ref,
  teamParams,
) async {
  final teamsUseCase = ref.watch(getTeamsUseCaseProvider);
  final membersUseCase = ref.watch(getWorkspaceMembersUseCaseProvider);
  final issuesUseCase = ref.watch(getAllIssuesUseCaseProvider);

  final teams = await _firstList<TeamEntity>(await teamsUseCase(teamParams));
  final members =
      await _firstList<MemberEntity>(await membersUseCase(teamParams.workspaceId!));

  var taskCount = 0;
  for (final team in teams) {
    final result = await issuesUseCase(
      GetAllIssuesParams(
        workspaceId: teamParams.workspaceId!,
        teamId: team.id.toString(),
        owner: team.resolvedOwner,
        repo: team.resolvedRepo,
      ),
    );
    result.fold(
      (_) {},
      (issues) {
        taskCount += issues.length;
        ref.read(teamTaskCountsProvider.notifier).setCount(
              teamTasksKey(
                workspaceId: teamParams.workspaceId!,
                teamId: team.id.toString(),
              ),
              issues.length,
            );
      },
    );
  }

  return WorkspaceCardStats(
    teamCount: teams.length,
    memberCount: members.length,
    taskCount: taskCount,
  );
});

Future<List<T>> _firstList<T>(
  Either<Failure, Stream<List<T>>> either,
) {
  return either.fold(
    (failure) async => <T>[],
    (stream) async {
      try {
        return await stream.first.timeout(
          const Duration(seconds: 8),
          onTimeout: () => <T>[],
        );
      } catch (_) {
        return <T>[];
      }
    },
  );
}
