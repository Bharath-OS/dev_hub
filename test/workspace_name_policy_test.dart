import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/domain/workspace_name_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('duplicate name is case-insensitive and trims whitespace', () {
    final existing = [
      WorkspaceEntity(
        id: '1',
        name: 'Alpha Hub',
        orgId: 'o',
        githubOrgLogin: 'acme',
        repositoryName: 'acme/a',
        adminId: '1',
      ),
    ];
    expect(
      WorkspaceNamePolicy.isDuplicateName(
        name: ' alpha hub ',
        existing: existing,
      ),
      isTrue,
    );
    expect(
      WorkspaceNamePolicy.isDuplicateName(
        name: 'Beta',
        existing: existing,
      ),
      isFalse,
    );
  });

  test('edit flow excludes current workspace id', () {
    final existing = [
      WorkspaceEntity(
        id: 'ws-1',
        name: 'Alpha',
        orgId: 'o',
        githubOrgLogin: 'acme',
        repositoryName: 'acme/a',
        adminId: '1',
      ),
    ];
    expect(
      WorkspaceNamePolicy.isDuplicateName(
        name: 'Alpha',
        existing: existing,
        excludingWorkspaceId: 'ws-1',
      ),
      isFalse,
    );
  });
}