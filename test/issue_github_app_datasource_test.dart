import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/task_management/data/datasource/issue_github_datasource.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'create issue calls the GitHub App function and not a user token',
    () async {
      final calls = <Map<String, dynamic>>[];
      final datasource = IssueGithubDatasourceImpl(
        call: (name, data) async {
          calls.add({'name': name, ...data});
          return {
            'number': 4,
            'title': data['title'],
            'html_url': 'https://github.com/acme/app/issues/4',
            'state': 'open',
          };
        },
      );

      final response = await datasource.createIssue(
        CreateIssueParams(
          title: 'Ship login',
          description: 'Details',
          workspaceId: 'ws-1',
          teamId: '11',
          owner: 'acme',
          repo: 'app',
          assignees: const ['sam'],
        ),
      );

      expect(response.statusCode, 201);
      expect(response.data['number'], 4);
      expect(calls.single['name'], 'create_github_issue');
      expect(calls.single['workspaceId'], 'ws-1');
      expect(calls.single.containsKey('accessToken'), isFalse);
    },
  );

  test('close issue calls update_github_issue', () async {
    String? called;
    final datasource = IssueGithubDatasourceImpl(
      call: (name, data) async {
        called = name;
        expect(data['state'], 'closed');
        expect(data['stateReason'], 'completed');
        return {
          'number': 4,
          'state': 'closed',
          'html_url': 'https://example.test',
        };
      },
    );

    final response = await datasource.updateIssue(
      UpdateIssueParams(
        issueId: '4',
        owner: 'acme',
        repo: 'app',
        workspaceId: 'ws-1',
        teamId: '11',
        state: 'completed',
        stateReason: 'completed',
      ),
    );
    expect(called, 'update_github_issue');
    expect(response.statusCode, 200);
  });

  test('missing installation message from the function is shown', () async {
    final datasource = IssueGithubDatasourceImpl(
      call: (name, data) async {
        throw Failure(
          'Connect the Dev Hub GitHub App for this workspace, then try again.',
        );
      },
    );

    expect(
      () => datasource.createIssue(
        CreateIssueParams(
          title: 'Ship login',
          description: '',
          workspaceId: 'ws-1',
          teamId: '11',
          owner: 'acme',
          repo: 'app',
        ),
      ),
      throwsA(
        isA<Failure>().having(
          (failure) => failure.message,
          'message',
          contains('GitHub App'),
        ),
      ),
    );
  });

  test('missing workspace is rejected before the function call', () async {
    var called = false;
    final datasource = IssueGithubDatasourceImpl(
      call: (name, data) async {
        called = true;
        return {};
      },
    );

    expect(
      () => datasource.createIssue(
        CreateIssueParams(
          title: 'Ship login',
          description: '',
          workspaceId: '',
          teamId: '11',
          owner: 'acme',
          repo: 'app',
        ),
      ),
      throwsA(isA<Failure>()),
    );
    expect(called, isFalse);
  });
}
