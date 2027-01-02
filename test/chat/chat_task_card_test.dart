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

IssueModel _withState(IssueModel issue, String state) =>
    IssueModel.fromFirestore({...issue.toFirestore(), 'state': state});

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
  String generateId({
    required String workspaceId,
    required String teamId,
    bool announcement = false,
  }) =>
      'm1';

  @override
  Future<MessageModel> sendTextMessage(
    MessageModel message, {
    bool isRetry = false,
    bool announcement = false,
  }) async {
    stored = message.toFirestore();
    return message;
  }
}

/// Moves [issue] to [state] and returns the stored chat message, if one was posted.
Future<MessageEntity?> _move(IssueModel issue, String state) async {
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
      state: state,
      actorLogin: 'alex',
      actorUid: 'alex-uid',
    ),
  );
  final stored = chat.stored;
  if (stored == null) return null;
  return MessageModel.fromFirestore(id: 'm1', data: stored);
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

  testWidgets('workspace start shows only the sentence and opens the task', (
    tester,
  ) async {
    final issue = _issue();
    final message = await _move(issue, 'started');
    expect(message, isNotNull);
    expect(message!.text, 'alex started Update the README');
    expect(message.prUrl, isNull);
    String? opened;
    await _pump(
      tester,
      message,
      tasks: {'abc': issue.toEntity()},
      onOpen: (id) => opened = id,
    );

    expect(find.byType(ChatTaskCard), findsOneWidget);
    expect(find.byType(ChatTextMessageBubble), findsNothing);
    expect(find.text('Task started'), findsOneWidget);
    expect(find.byIcon(Icons.assignment_outlined), findsOneWidget);
    final body = _rich('alex started the task Update the README.');
    expect(body, findsOneWidget);
    expect(find.textContaining('MVP', findRichText: true), findsNothing);
    expect(find.textContaining('PR'), findsNothing);

    await tester.tap(body);
    expect(opened, 'abc');
  });

  test('GitHub start and manual in-progress do not post a chat card', () async {
    expect(await _move(_issue(githubNumber: 7), 'started'), isNull);
    expect(
      await _move(_withState(_issue(githubNumber: 7), 'started'), 'in_progress'),
      isNull,
    );
    expect(
      await _move(_withState(_issue(), 'started'), 'in_progress'),
      isNull,
    );
  });

  testWidgets('completion stays in chat without a pull request link', (
    tester,
  ) async {
    final issue = _withState(_issue(pr: _pr), 'in_progress');
    final message = await _move(issue, 'completed');
    expect(message, isNotNull);
    expect(message!.prUrl, isNull);
    await _pump(
      tester,
      message,
      tasks: {'abc': issue.toEntity()},
    );
    expect(find.text('Task completed'), findsOneWidget);
    expect(find.byIcon(Icons.assignment_turned_in_outlined), findsOneWidget);
    expect(_rich('alex completed the task Update the README.'), findsOneWidget);
    expect(find.textContaining('View PR'), findsNothing);
  });

  testWidgets('an older GitHub start card is hidden', (tester) async {
    await _pump(
      tester,
      _legacy('alex started Fix login'),
      tasks: {'7': _issue(githubNumber: 7).toEntity()},
    );
    expect(find.byType(ChatTaskCard), findsNothing);
    expect(find.text('Task started'), findsNothing);
  });

  testWidgets('PR link opens the PR without opening the task', (tester) async {
    String? url;
    String? opened;
    await _pump(
      tester,
      _prMessage('prOpened', actor: 'sam'),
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
    expect(find.text('Pull request opened'), findsOneWidget);
    expect(find.byIcon(Icons.call_split_rounded), findsOneWidget);
    expect(
      _rich('sam opened a pull request for the task Fix login.'),
      findsOneWidget,
    );
    expect(find.text('View PR #42'), findsOneWidget);
    await tester.tap(find.text('Pull request opened'));
    expect(opened, '7');

    await _pump(tester, _prMessage('prMerged'));
    expect(find.text('Pull request merged'), findsOneWidget);
    expect(find.byIcon(Icons.call_merge_rounded), findsOneWidget);
    expect(
      _rich('The pull request for the task Fix login was merged.'),
      findsOneWidget,
    );

    await _pump(tester, _prMessage('prClosed', actor: 'sam'));
    expect(find.text('Pull request closed'), findsOneWidget);
    expect(find.byIcon(Icons.call_split_rounded), findsOneWidget);
    expect(find.byIcon(Icons.call_merge_rounded), findsNothing);
  });

  testWidgets('older messages fall back to the loaded task', (tester) async {
    final tasks = {'7': _issue(githubNumber: 7, pr: _pr).toEntity()};
    await _pump(tester, _legacy('alex completed Fix login'), tasks: tasks);
    expect(find.text('Task completed'), findsOneWidget);
    expect(find.text('View PR #42'), findsNothing);

    await _pump(tester, _prMessage('prOpened'), tasks: tasks);
    expect(
      find.textContaining('sam opened a pull request', findRichText: true),
      findsOneWidget,
    );
  });

  test('completion and reopen read the same from stored and older messages', () {
    for (final from in [TaskStatus.started, TaskStatus.inProgress]) {
      final stored = TaskChatCardModel.statusChanged(
        actor: 'alex',
        text: '',
        taskTitle: 'Fix login',
        details: TaskStatusChatDetails(
          fromStatus: TaskStatusWorkflow.firestoreStateFor(from),
          toStatus: 'completed',
        ),
      );
      final legacy = TaskChatCardModel.statusChanged(
        actor: 'alex',
        text: TaskStatusWorkflow.teamChatStatusMessage(
          actorName: 'alex',
          taskTitle: 'Fix login',
          from: from,
          to: TaskStatus.completed,
        ),
        taskTitle: 'Fix login',
      );
      expect(stored.headline, 'Task completed');
      expect(stored.plainText, 'alex completed the task Fix login.');
      expect(legacy.headline, stored.headline);
      expect(legacy.plainText, stored.plainText);
    }

    final reopened = TaskChatCardModel.statusChanged(
      actor: 'alex',
      text: 'alex reopened Fix login',
      taskTitle: 'Fix login',
    );
    expect(reopened.headline, 'Task reopened');
    expect(reopened.plainText, 'alex reopened the task Fix login.');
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
      'sam merged the pull request for the task Fix login.',
    );
    expect(model('prMerged').headline, 'Pull request merged');
    expect(
      model('prClosed', 'sam').plainText,
      'sam closed the pull request for the task Fix login without merging.',
    );
    expect(model('prClosed').headline, 'Pull request closed');
    expect(
      model('prApproved').plainText,
      'The pull request for the task Fix login was approved.',
    );
    expect(model('prApproved').headline, 'Pull request approved');
    expect(model('other').headline, 'Task updated');
  });
}
