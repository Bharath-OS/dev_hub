import 'package:dev_hub/features/chat/chat/chat_task_card.dart';
import 'package:dev_hub/features/chat/chat/chat_text_message_bubble.dart';
import 'package:dev_hub/features/chat/data/datasource/chat_firestore_datasource.dart';
import 'package:dev_hub/features/chat/data/models/message_model.dart';
import 'package:dev_hub/features/chat/data/repository/chat_repository_impl.dart';
import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/entity/task_status_chat_details.dart';
import 'package:dev_hub/features/chat/domain/mappers/task_chat_card_model.dart';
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

MessageEntity _prMessage(String event, {String? actor}) =>
    MessageModel.fromFirestore(
      id: 'p1',
      data: {
        'senderId': 'github',
        'senderName': 'GitHub',
        'type': 'pullRequest',
        'text': 'GitHub opened a pull request for Fix login',
        'createdAt': DateTime(2026, 12, 27, 19),
        'prEvent': event,
        'prNumber': 42,
        'prTitle': 'Fix',
        'prUrl': _pr.htmlUrl,
        'prActorLogin': ?actor,
        'taskId': '7',
        'taskTitle': 'Fix login',
      },
    );

Finder _rich(String text) => find.text(text, findRichText: true);

void main() {
  testWidgets('created card names the task and assignees', (tester) async {
    await _pump(
      tester,
      MessageEntity(
        id: 'c1',
        workspaceId: 'ws',
        teamId: '1',
        senderId: 'alex-uid',
        senderName: 'alex',
        type: 'taskCreated',
        text: '',
        createdAt: DateTime(2026, 12, 27, 19),
        status: 'sent',
        taskId: '7',
        taskTitle: 'Fix login',
        assigneeLogins: const ['sam', 'kim'],
      ),
      tasks: {'7': _issue(githubNumber: 7, pr: _pr).toEntity()},
    );
    expect(find.text('Task created'), findsOneWidget);
    expect(find.text('7:00 PM'), findsOneWidget);
    expect(
      _rich('alex created the task Fix login and assigned it to sam and kim.'),
      findsOneWidget,
    );
    expect(find.textContaining('View PR'), findsNothing);
  });

  testWidgets('status change shows only the sentence and opens the task', (
    tester,
  ) async {
    final message = await _start(_issue());
    expect(message.text, 'alex started Update the README');
    String? opened;
    await _pump(tester, message, onOpen: (id) => opened = id);

    expect(find.byType(ChatTaskCard), findsOneWidget);
    expect(find.byType(ChatTextMessageBubble), findsNothing);
    expect(find.text('Task started'), findsOneWidget);
    final body = _rich('alex started the task Update the README.');
    expect(body, findsOneWidget);
    expect(find.textContaining('MVP', findRichText: true), findsNothing);
    expect(find.textContaining('PR'), findsNothing);

    await tester.tap(body);
    expect(opened, 'abc');
  });

  testWidgets('PR link opens the PR without opening the task', (tester) async {
    final message = await _start(_issue(githubNumber: 7, pr: _pr));
    String? url;
    String? opened;
    await _pump(
      tester,
      message,
      onGitHub: (u) => url = u,
      onOpen: (id) => opened = id,
    );
    await tester.tap(find.text('View PR #42'));
    expect(url, _pr.htmlUrl);
    expect(opened, isNull);
  });

  testWidgets('PR events render as task cards', (tester) async {
    String? opened;
    await _pump(
      tester,
      _prMessage('prOpened', actor: 'sam'),
      onOpen: (id) => opened = id,
    );
    expect(find.byType(ChatTaskCard), findsOneWidget);
    expect(find.text('Task in progress'), findsOneWidget);
    expect(
      _rich(
        'sam opened a pull request and moved the task Fix login to In Progress.',
      ),
      findsOneWidget,
    );
    expect(find.text('View PR #42'), findsOneWidget);
    await tester.tap(find.text('Task in progress'));
    expect(opened, '7');

    await _pump(tester, _prMessage('prMerged'));
    expect(find.text('Task completed'), findsOneWidget);
    expect(
      _rich(
        'The task Fix login was completed when the pull request was merged.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('older messages fall back to the loaded task', (tester) async {
    final tasks = {'7': _issue(githubNumber: 7, pr: _pr).toEntity()};
    await _pump(tester, _legacy('alex completed Fix login'), tasks: tasks);
    expect(find.text('Task completed'), findsOneWidget);
    expect(find.text('View PR #42'), findsOneWidget);

    await _pump(tester, _prMessage('prOpened'), tasks: tasks);
    expect(
      find.textContaining('sam opened a pull request', findRichText: true),
      findsOneWidget,
    );
  });

  test('every transition reads the same from stored and older messages', () {
    const expected = {
      TaskStatus.created: 'Task moved to Created',
      TaskStatus.started: 'Task started',
      TaskStatus.inProgress: 'Task in progress',
      TaskStatus.completed: 'Task completed',
    };
    for (final from in TaskStatus.values) {
      for (final to in TaskStatusWorkflow.availableTransitions(from)) {
        final stored = TaskChatCardModel.statusChanged(
          actor: 'alex',
          text: '',
          taskTitle: 'Fix login',
          details: TaskStatusChatDetails(
            fromStatus: TaskStatusWorkflow.firestoreStateFor(from),
            toStatus: TaskStatusWorkflow.firestoreStateFor(to),
          ),
        );
        final legacy = TaskChatCardModel.statusChanged(
          actor: 'alex',
          text: TaskStatusWorkflow.teamChatStatusMessage(
            actorName: 'alex',
            taskTitle: 'Fix login',
            from: from,
            to: to,
          ),
          taskTitle: 'Fix login',
        );
        expect(
          stored.headline,
          TaskStatusWorkflow.isFinished(from) ? 'Task reopened' : expected[to],
        );
        expect(stored.plainText, startsWith('alex '));
        expect(stored.plainText, contains('the task Fix login'));
        expect(legacy.headline, stored.headline);
        expect(legacy.plainText, stored.plainText);
      }
    }
    expect(
      TaskChatCardModel.statusChanged(
        actor: 'alex',
        text: 'something else',
      ).plainText,
      'alex updated a task.',
    );
  });

  test('other PR events describe the linked task', () {
    TaskChatCardModel model(String event, [String? actor]) =>
        TaskChatCardModel.pullRequest(
          event: event,
          actor: actor,
          taskTitle: 'Fix login',
        );
    expect(
      model('prMerged', 'sam').plainText,
      'sam merged the pull request and completed the task Fix login.',
    );
    expect(
      model('prClosed', 'sam').plainText,
      'sam closed the pull request for the task Fix login without merging.',
    );
    expect(
      model('prApproved').plainText,
      'The pull request for the task Fix login was approved.',
    );
    expect(model('prApproved').headline, 'Task in progress');
    expect(model('other').headline, 'Task updated');
  });
}
