import 'package:dev_hub/features/task_management/domain/create_task_github_option.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CreateTaskGitHubOption', () {
    test('defaults unchecked even when repo and app are ready', () {
      expect(
        CreateTaskGitHubOption.defaultChecked(
          hasLinkedRepo: true,
          githubAppReady: true,
        ),
        isFalse,
      );
    });

    test('cannot offer GitHub issue without app even if repo linked', () {
      expect(
        CreateTaskGitHubOption.canOffer(
          hasLinkedRepo: true,
          githubAppReady: false,
        ),
        isFalse,
      );
    });

    test('never resolves createGitHubIssue true when app missing', () {
      expect(
        CreateTaskGitHubOption.resolveCreateGitHubIssue(
          userWantsGitHubIssue: true,
          hasLinkedRepo: true,
          githubAppReady: false,
        ),
        isFalse,
      );
    });

    test('allows opt-in only when repo and app are ready', () {
      expect(
        CreateTaskGitHubOption.resolveCreateGitHubIssue(
          userWantsGitHubIssue: true,
          hasLinkedRepo: true,
          githubAppReady: true,
        ),
        isTrue,
      );
      expect(
        CreateTaskGitHubOption.resolveCreateGitHubIssue(
          userWantsGitHubIssue: false,
          hasLinkedRepo: true,
          githubAppReady: true,
        ),
        isFalse,
      );
    });

    test(
      'subtitle explains missing GitHub App without blocking local create',
      () {
        final text = CreateTaskGitHubOption.subtitle(
          hasLinkedRepo: true,
          githubAppReady: false,
        );
        expect(text.toLowerCase(), contains('github app'));
        expect(text.toLowerCase(), contains('local task'));
      },
    );
  });
}
