import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/choose_org_filter.dart';
import 'package:flutter_test/flutter_test.dart';

GitHubOrgInfo _org(String login) =>
    GitHubOrgInfo(id: login, login: login, avatarUrl: '', role: 'admin');

void main() {
  final acme = _org('acme');
  final beta = _org('beta');

  test('continue stays disabled with one organization', () {
    expect(
      canContinueOrganizationSelection(
        organizations: [acme],
        selected: acme,
        currentOrganizationId: 'acme',
        currentOrganizationLogin: 'acme',
      ),
      isFalse,
    );
  });

  test('continue stays disabled when the current organization is selected', () {
    expect(
      canContinueOrganizationSelection(
        organizations: [acme, beta],
        selected: acme,
        currentOrganizationId: 'acme',
        currentOrganizationLogin: 'acme',
      ),
      isFalse,
    );
  });

  test('continue enables after selecting a different organization', () {
    expect(
      canContinueOrganizationSelection(
        organizations: [acme, beta],
        selected: beta,
        currentOrganizationId: 'acme',
        currentOrganizationLogin: 'acme',
      ),
      isTrue,
    );
  });

  test('first login allows continue after selecting one of several orgs', () {
    expect(
      canContinueOrganizationSelection(
        organizations: [acme, beta],
        selected: beta,
        currentOrganizationId: null,
        currentOrganizationLogin: null,
      ),
      isTrue,
    );
  });
}
