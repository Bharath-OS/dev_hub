import 'package:dev_hub/features/chat/chat/chat_task_status_card.dart';
import 'package:dev_hub/features/chat/chat/chat_text_message_bubble.dart';
import 'package:dev_hub/features/chat/data/datasource/chat_firestore_datasource.dart';
import 'package:dev_hub/features/chat/data/models/message_model.dart';
import 'package:dev_hub/features/chat/data/repository/chat_repository_impl.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/mappers/task_status_chat_card_model.dart';
import 'package:dev_hub/features/chat/presentation/widgets/chat_message_list.dart';
import 'package:dev_hub/features/task_management/data/datasource/issue_github_datasource.dart';
import 'package:dev_hub/features/task_management/data/datasource/issue_remote_datasource.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/data/repository/issue_repository_impl.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';
import 'package:dev_hub/features/task_management/params/issue_params.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _pr = TaskLinkedPr(
  number: 42,
  htmlUrl: 'https://github.com/acme/app/pull/42',
  title: 'Fix',
  state: 'closed',
  merged: false,
  authorLogin: 'sam',
);

IssueModel _issue({int? githubNumber, TaskLinkedPr? pr}) => IssueModel(
  issueId: githubNumber?.toString() ?? 'abc',
  githubIssueNumber: githubNumber,
  title: 'Update the README',
  description: '',
  workspaceId: 'ws',
  teamId: '1',
  createdAt: '2026-12-01',
  updatedAt: '2026-12-01',
  state: 'created',
  assignees: const ['sam'],
  priority: 'high',
  dueDate: '2026-12-31',
  milestone: 'MVP',
  linkedPr: pr,
);

class _Issues extends Fake implements IssueRemoteDatasource {
  _Issues(this.issue);
  IssueModel issue;

  @override
  Future<IssueModel> getIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
  }) async => issue;

  @override
  Future<IssueModel> updateIssue({
    required String workspaceId,
    required String teamId,
    required String issueId,
    required Map<String, dynamic> data,
  }) async {
    issue = IssueModel.fromFirestore({...issue.toFirestore(), ...data});
    return issue;
  }
}

class _GitHub extends Fake implements IssueGithubDatasource {}

class _Chat extends Fake implements ChatFirestoreDatasource {
  Map<String, dynamic>? stored;

  @override
  String generateId({required String workspaceId, required String teamId}) =>
      'm1';

  @override
  Future<MessageModel> sendTextMessage(
    MessageModel message, {
    bool isRetry = false,
  }) async {
    stored = message.toFirestore();
    return message;
  }
}

/// Starts [issue] and returns the chat message as read back from Firestore.
Future<MessageEntity> _start(IssueModel issue) async {
  final chat = _Chat();
  final repo = IssueRepositoryImpl(
    issueRemoteDatasource: _Issues(issue),
    issueGithubDatasource: _GitHub(),
    chatRepository: ChatRepositoryImpl(remoteDatasource: chat),
  );
  await repo.updateIssue(
    UpdateIssueParams(
      issueId: issue.issueId,
      owner: 'acme',
      repo: 'app',
      workspaceId: 'ws',
      teamId: '1',
      state: 'started',
      actorLogin: 'alex',
      actorUid: 'alex-uid',
    ),
  );
  return MessageModel.fromFirestore(id: 'm1', data: chat.stored!);
}

MessageEntity _legacy(String text, {String title = 'Fix login'}) =>
    MessageEntity(
      id: 'm0',
      workspaceId: 'ws',
      teamId: '1',
      senderId: 'alex-uid',
      senderName: 'alex',
      type: 'taskStatusChanged',
      text: text,
      createdAt: DateTime(2026, 12, 27, 19),
      status: 'sent',
      taskId: '7',
      taskTitle: title,
    );

Future<void> _pump(
  WidgetTester tester,
  MessageEntity message, {
  Map<String, TasksEntity> tasks = const {},
  ValueChanged<String>? onOpen,
  ValueChanged<String>? onGitHub,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final scroll = ScrollController();
  addTearDown(scroll.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ChatMessageList(
          messages: [message],
          currentUserId: 'me',
          scrollController: scroll,
          tasksById: tasks,
          onOpenTask: (m) => onOpen?.call(m.taskId!),
          onViewGitHub: (url) => onGitHub?.call(url),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('status change renders a card without PR info for plain tasks', (
    tester,
  ) async {
    final message = await _start(_issue());
    expect(message.text, 'alex started Update the README');
    String? opened;
    await _pump(tester, message, onOpen: (id) => opened = id);

    expect(find.byType(ChatTaskStatusCard), findsOneWidget);
    expect(find.byType(ChatTextMessageBubble), findsNothing);
    expect(find.text('Task started'), findsOneWidget);
    expect(find.text('Update the README'), findsOneWidget);
    expect(find.text('Created to Started'), findsOneWidget);
    expect(find.text('Updated by alex'), findsOneWidget);
    expect(find.text('High priority'), findsOneWidget);
    expect(find.text('@sam'), findsOneWidget);
    expect(find.text('Due Dec 31, 2026'), findsOneWidget);
    expect(find.text('MVP'), findsOneWidget);
    expect(find.textContaining('PR'), findsNothing);
    expect(find.textContaining('GitHub issue'), findsNothing);

    await tester.tap(find.text('Open task'));
    expect(opened, 'abc');
  });

  testWidgets('GitHub-backed task shows and opens its linked PR', (
    tester,
  ) async {
    final message = await _start(_issue(githubNumber: 7, pr: _pr));
    String? url;
    await _pump(tester, message, onGitHub: (u) => url = u);

    expect(find.text('GitHub issue #7'), findsOneWidget);
    expect(find.text('PR #42'), findsOneWidget);
    await tester.tap(find.text('View PR'));
    expect(url, _pr.htmlUrl);
  });

  testWidgets('GitHub-backed task without a PR says so', (tester) async {
    await _pump(tester, await _start(_issue(githubNumber: 7)));
    expect(find.text('No PR linked'), findsOneWidget);
    expect(find.text('Open task'), findsOneWidget);
  });

  testWidgets('older messages use the loaded task for details', (tester) async {
    await _pump(
      tester,
      _legacy('alex completed Fix login'),
      tasks: {'7': _issue(githubNumber: 7, pr: _pr).toEntity()},
    );
    expect(find.text('Task completed'), findsOneWidget);
    expect(find.text('Status: Completed'), findsOneWidget);
    expect(find.text('PR #42'), findsOneWidget);
  });

  test('recovers the status of every older message format', () {
    for (final from in TaskStatus.values) {
      for (final to in TaskStatusWorkflow.availableTransitions(from)) {
        final model = TaskStatusChatCardModel.from(
          text: TaskStatusWorkflow.teamChatStatusMessage(
            actorName: 'alex',
            taskTitle: 'Fix login',
            from: from,
            to: to,
          ),
          taskTitle: 'Fix login',
        );
        expect(model.toStatus, to);
        expect(model.hasDetails, isFalse);
        if (TaskStatusWorkflow.isFinished(from)) {
          expect(model.headline, 'Task reopened');
        }
      }
    }
    expect(
      TaskStatusChatCardModel.from(
        text: 'alex submitted Fix login for review',
        taskTitle: 'Fix login',
      ).toStatus,
      TaskStatus.inProgress,
    );
    expect(
      TaskStatusChatCardModel.from(text: 'something else').headline,
      'Task updated',
    );
  });
}
