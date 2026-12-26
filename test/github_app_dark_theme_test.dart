import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/github_app/data/model/github_app_installation_model.dart';
import 'package:dev_hub/features/github_app/domain/entity/github_app_installation_entity.dart';
import 'package:dev_hub/features/github_app/domain/repository/github_app_repository.dart';
import 'package:dev_hub/features/github_app/domain/usecases/github_app_usecases.dart';
import 'package:dev_hub/features/github_app/presentation/pages/github_app_connect_screen.dart';
import 'package:dev_hub/features/github_app/presentation/providers/github_app_providers.dart';
import 'package:dev_hub/features/github_app/presentation/widgets/github_app_status_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';

class _Repo implements GitHubAppRepository {
  @override
  Stream<GitHubAppInstallationEntity> watchInstallation(String workspaceId) =>
      Stream.value(const GitHubAppInstallationModel());

  @override
  Future<Either<Failure, String>> prepareInstallUrl(String workspaceId) async =>
      right('https://example.com');

  @override
  Future<Either<Failure, GitHubAppInstallationEntity>> refreshInstallation(
    String workspaceId,
  ) async => right(const GitHubAppInstallationModel());

  @override
  Future<Either<Failure, int>> syncTeam({
    required String workspaceId,
    required String teamId,
  }) async => right(0);
}

void main() {
  testWidgets(
    'connect screen and status card use theme-aware text in dark mode',
    (tester) async {
      final repo = _Repo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            watchGitHubAppInstallationUseCaseProvider.overrideWithValue(
              WatchGitHubAppInstallationUseCase(repo),
            ),
            prepareGitHubAppInstallUseCaseProvider.overrideWithValue(
              PrepareGitHubAppInstallUseCase(repo),
            ),
            refreshGitHubAppInstallationUseCaseProvider.overrideWithValue(
              RefreshGitHubAppInstallationUseCase(repo),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const GitHubAppConnectScreen(workspaceId: 'ws'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(
        find.byType(GitHubAppStatusCard),
      );
      final heading = AppColors.headingOf(context);
      final muted = AppColors.mutedOf(context);

      expect(heading, isNot(AppColors.headingTextColor));
      expect(muted, isNot(AppColors.mutedTextColor));

      final title = tester.widget<Text>(find.text('GitHub App').first);
      expect(title.style?.color, heading);

      final section = tester.widget<Text>(
        find.text('Partial repository access'),
      );
      expect(section.style?.color, heading);

      final body = tester.widget<Text>(
        find.textContaining('Only select repositories'),
      );
      expect(body.style?.color, muted);

      final statusTitle = tester.widget<Text>(
        find.text('GitHub App not linked to this workspace'),
      );
      expect(statusTitle.style?.color, heading);

      final statusBody = tester.widget<Text>(
        find.textContaining('tap Refresh status'),
      );
      expect(statusBody.style?.color, muted);
    },
  );
}
