import 'package:dev_hub/features/auth/domain/github_login_scopes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('login requests only user and read:org', () {
    expect(githubLoginScopes, ['user', 'read:org']);
    expect(githubLoginScopes, isNot(contains('repo')));
    expect(githubLoginScopes, isNot(contains('admin:org')));
  });
}
