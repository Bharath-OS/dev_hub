import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final watchGitHubAppInstallationUseCaseProvider =
    Provider<WatchGitHubAppInstallationUseCase>(
      (ref) =>
          throw UnimplementedError('watchGitHubAppInstallationUseCaseProvider'),
    );

final prepareGitHubAppInstallUseCaseProvider =
    Provider<PrepareGitHubAppInstallUseCase>(
      (ref) =>
          throw UnimplementedError('prepareGitHubAppInstallUseCaseProvider'),
    );

final refreshGitHubAppInstallationUseCaseProvider =
    Provider<RefreshGitHubAppInstallationUseCase>(
      (ref) => throw UnimplementedError(
        'refreshGitHubAppInstallationUseCaseProvider',
      ),
    );

final syncTeamGitHubUseCaseProvider = Provider<SyncTeamGitHubUseCase>(
  (ref) => throw UnimplementedError('syncTeamGitHubUseCaseProvider'),
);

class GitHubAppAwaitingInstall extends Notifier<bool> {
  @override
  bool build() => false;

  void markAwaiting() => state = true;

  void clear() => state = false;
}

/// True after the user opened GitHub to install, until refresh links the workspace.
final githubAppAwaitingInstallProvider =
    NotifierProvider<GitHubAppAwaitingInstall, bool>(
      GitHubAppAwaitingInstall.new,
    );

final githubAppInstallationProvider =
    StreamProvider.family<GitHubAppInstallationEntity, String>((
      ref,
      workspaceId,
    ) {
      final useCase = ref.watch(watchGitHubAppInstallationUseCaseProvider);
      return useCase.call(workspaceId);
    });

class GitHubAppActionsNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<String?> prepareInstall(String workspaceId) async {
    state = const AsyncLoading();
    final useCase = ref.read(prepareGitHubAppInstallUseCaseProvider);
    final result = await useCase.call(workspaceId);
    return result.fold(
      (failure) {
        state = AsyncError(failure.message, StackTrace.current);
        return null;
      },
      (url) {
        state = const AsyncData(null);
        ref.read(githubAppAwaitingInstallProvider.notifier).markAwaiting();
        return url;
      },
    );
  }

  Future<String?> refresh(String workspaceId) async {
    state = const AsyncLoading();
    final useCase = ref.read(refreshGitHubAppInstallationUseCaseProvider);
    final result = await useCase.call(workspaceId);
    return result.fold(
      (failure) {
        state = AsyncError(failure.message, StackTrace.current);
        return failure.message;
      },
      (_) {
        state = const AsyncData(null);
        ref.read(githubAppAwaitingInstallProvider.notifier).clear();
        return null;
      },
    );
  }

  Future<String?> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async {
    state = const AsyncLoading();
    final useCase = ref.read(syncTeamGitHubUseCaseProvider);
    final result = await useCase.call(
      SyncTeamGitHubParams(workspaceId: workspaceId, teamId: teamId),
    );
    return result.fold(
      (failure) {
        state = AsyncError(failure.message, StackTrace.current);
        return failure.message;
      },
      (_) {
        state = const AsyncData(null);
        return null;
      },
    );
  }
}

final githubAppActionsProvider =
    NotifierProvider<GitHubAppActionsNotifier, AsyncValue<void>>(
      GitHubAppActionsNotifier.new,
    );
