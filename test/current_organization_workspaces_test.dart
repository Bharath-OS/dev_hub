import 'package:dev_hub/features/workspace/domain/current_organization_workspaces.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:flutter_test/flutter_test.dart';

WorkspaceEntity _workspace({
  required String id,
  required String orgId,
  required String login,
}) {
  return WorkspaceEntity(
    id: id,
    name: id,
    orgId: orgId,
    githubOrgLogin: login,
    repositoryName: '$login/app',
    adminId: '1',
  );
}

void main() {
  final acme = _workspace(id: 'ws-acme', orgId: '1', login: 'acme');
  final beta = _workspace(id: 'ws-beta', orgId: '2', login: 'beta');
  final missingId = _workspace(id: 'ws-login', orgId: '', login: 'beta');

  test('keeps workspaces whose org id matches the current organization', () {
    final kept = workspacesForCurrentOrganization(
      workspaces: [acme, beta],
      currentOrganizationId: '1',
      currentOrganizationLogin: 'acme',
    );
    expect(kept.map((workspace) => workspace.id), ['ws-acme']);
  });

  test('falls back to organization login when the workspace id is missing', () {
    final kept = workspacesForCurrentOrganization(
      workspaces: [acme, missingId],
      currentOrganizationId: '2',
      currentOrganizationLogin: 'beta',
    );
    expect(kept.map((workspace) => workspace.id), ['ws-login']);
  });
}
