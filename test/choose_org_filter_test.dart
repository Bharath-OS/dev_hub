import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/choose_org_filter.dart';
import 'package:flutter_test/flutter_test.dart';

GitHubOrgInfo _org(String login, String role) => GitHubOrgInfo(
      id: login,
      login: login,
      avatarUrl: '',
      role: role,
    );

void main() {
  final orgs = [
    _org('acme', 'admin'),
    _org('acme-labs', 'admin'),
  ];

  test('member filter can be empty when every org is admin', () {
    expect(
      filterOrganizations(orgs, OrgFilter.member),
      isEmpty,
    );
  });

  test('reconcileOrgSelection clears selection when filter has no matches', () {
    expect(
      reconcileOrgSelection(
        selected: orgs.first,
        visible: const [],
      ),
      isNull,
    );
  });
}