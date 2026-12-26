import 'package:dev_hub/features/auth/data/models/user_model.dart';
import 'package:dev_hub/features/auth/domain/session_user_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

UserModel _baseUser({int githubId = 0, String githubUsername = ''}) {
  return UserModel(
    id: 'firebase-uid-1',
    githubId: githubId,
    githubUsername: githubUsername,
    displayName: 'Stored Name',
    email: 'user@example.com',
    avatarUrl: 'https://example.com/a.png',
    createdAt: DateTime(2024, 1, 1),
    lastSeen: DateTime(2024, 1, 2),
  );
}

void main() {
  group('parseGitHubNumericId', () {
    test('parses positive numeric uid', () {
      expect(SessionUserResolver.parseGitHubNumericId('12345'), 12345);
    });

    test('returns null for empty or non-numeric uid', () {
      expect(SessionUserResolver.parseGitHubNumericId(''), isNull);
      expect(SessionUserResolver.parseGitHubNumericId('abc'), isNull);
    });
  });

  group('enrichWithGitHubProvider', () {
    test('fills missing githubId from provider uid', () {
      final user = _baseUser();
      final enriched = SessionUserResolver.enrichWithGitHubProvider(
        user,
        const GitHubProviderSnapshot(
          uid: '998877',
          displayName: 'bharath-os',
          email: 'b@users.noreply.github.com',
          photoUrl: 'https://avatars.githubusercontent.com/u/998877',
        ),
      );
      expect(enriched.githubId, 998877);
      expect(enriched.githubUsername, 'bharath-os');
    });

    test('keeps firestore githubId when already set', () {
      final user = _baseUser(githubId: 42, githubUsername: 'keep-me');
      final enriched = SessionUserResolver.enrichWithGitHubProvider(
        user,
        const GitHubProviderSnapshot(uid: '99', displayName: 'other'),
      );
      expect(enriched.githubId, 42);
      expect(enriched.githubUsername, 'keep-me');
    });

    test('does not change user when provider snapshot is null', () {
      final user = _baseUser(githubId: 7, githubUsername: 'x');
      final enriched = SessionUserResolver.enrichWithGitHubProvider(user, null);
      expect(enriched.githubId, 7);
      expect(enriched.githubUsername, 'x');
    });

    test('replaces Guest placeholder displayName with GitHub login', () {
      final user = UserModel(
        id: 'uid',
        githubId: 1,
        githubUsername: 'octocat',
        displayName: 'Guest',
        email: 'e@github.com',
        avatarUrl: null,
        createdAt: DateTime(2024),
        lastSeen: DateTime(2024),
      );
      final enriched = SessionUserResolver.enrichWithGitHubProvider(
        user,
        const GitHubProviderSnapshot(uid: '1', displayName: 'octocat'),
      );
      expect(enriched.displayName, 'octocat');
    });

    test('fills displayName and email only when missing on stored user', () {
      final user = UserModel(
        id: 'uid',
        githubId: 1,
        githubUsername: 'login',
        displayName: '',
        email: '',
        avatarUrl: null,
        createdAt: DateTime(2024),
        lastSeen: DateTime(2024),
      );
      final enriched = SessionUserResolver.enrichWithGitHubProvider(
        user,
        const GitHubProviderSnapshot(
          uid: '1',
          displayName: 'login',
          email: 'e@github.com',
          photoUrl: 'https://photo',
        ),
      );
      expect(enriched.displayName, 'login');
      expect(enriched.email, 'e@github.com');
      expect(enriched.avatarUrl, 'https://photo');
    });
  });

  group('userModelFromFirebaseProfile', () {
    test('builds model from firebase uid and provider snapshot', () {
      final model = SessionUserResolver.userModelFromFirebaseProfile(
        firebaseUid: 'fb-1',
        provider: const GitHubProviderSnapshot(
          uid: '555',
          displayName: 'dev',
          email: 'dev@users.noreply.github.com',
        ),
      );
      expect(model.id, 'fb-1');
      expect(model.githubId, 555);
      expect(model.githubUsername, 'dev');
    });
  });

  group('needsGitHubFieldsPersisted', () {
    test('true when enrichment changed github id or username', () {
      final before = _baseUser();
      final after = before.copyWith(githubId: 9, githubUsername: 'nine');
      expect(
        SessionUserResolver.needsGitHubFieldsPersisted(before, after),
        isTrue,
      );
    });

    test('false when unchanged', () {
      final user = _baseUser(githubId: 9, githubUsername: 'nine');
      expect(
        SessionUserResolver.needsGitHubFieldsPersisted(user, user),
        isFalse,
      );
    });
  });
}
