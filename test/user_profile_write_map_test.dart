import 'package:dev_hub/features/auth/data/models/user_model.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('profile write omits server-owned subscription and null fields', () {
    final user = UserModel(
      id: 'uid-1',
      githubId: 42,
      githubUsername: 'octocat',
      displayName: 'Octocat',
      email: 'octocat@example.com',
      avatarUrl: 'https://example.com/a.png',
      createdAt: DateTime.utc(2024, 1, 2),
      lastSeen: DateTime.utc(2024, 1, 3),
      subscription: SubscriptionInfo(plan: 'pro', status: 'active'),
      fcmToken: 'token',
    );

    final written = user.toProfileWriteMap();

    expect(written.containsKey('subscription'), isFalse);
    expect(written.containsKey('workspacesCreatedCount'), isFalse);
    expect(written.containsKey('workspaces'), isFalse);
    expect(written['githubId'], 42);
    expect(written['fcmToken'], 'token');
    expect(written['displayName'], 'Octocat');
  });

  test('profile write leaves out a missing push token', () {
    final user = UserModel(
      id: 'uid-1',
      githubId: 42,
      githubUsername: 'octocat',
      displayName: 'Octocat',
      email: 'octocat@example.com',
      createdAt: DateTime.utc(2024, 1, 2),
      lastSeen: DateTime.utc(2024, 1, 3),
    );

    expect(user.toProfileWriteMap().containsKey('fcmToken'), isFalse);
  });
}
