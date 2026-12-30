import 'package:dev_hub/features/membership/data/model/member_model.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_list_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

MemberModel _member(String login) => MemberModel(
  uid: login,
  workspaceId: 'ws',
  githubUsername: login,
  memberName: login,
  memberAvatarUrl: '',
  memberEmail: '',
  role: 'developer',
  invitedBy: null,
  joinedAt: DateTime(2026),
);

TasksEntity _task({
  DateTime? due,
  TaskStatus status = TaskStatus.created,
  List<String> assignees = const ['sam'],
  int? issue,
  TaskLinkedPr? pr,
}) => TasksEntity(
  id: 't1',
  title: 'Update the README.md file with setup instructions for everyone',
  description: 'remove the whatsapp mention.\nAnd tidy the rest of the page.',
  assignees: assignees.map(_member).toList(),
  priority: TaskPriority.high,
  workspaceId: 'ws',
  teamId: 1,
  createdAt: DateTime(2026, 1, 5),
  dueDate: due,
  status: status,
  githubIssueNumber: issue,
  linkedPr: pr,
);

const _pr = TaskLinkedPr(
  number: 1234,
  htmlUrl: 'https://github.com/acme/app/pull/1234',
  title: 'Fix',
  state: 'open',
  merged: false,
  authorLogin: 'sam',
);

Future<void> _pump(WidgetTester tester, Widget tile, {double width = 400}) {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.all(16), child: tile),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the due date, or a placeholder when unset', (
    tester,
  ) async {
    await _pump(tester, TaskListTile(task: _task(), onTap: () {}));
    expect(find.text('No due date'), findsOneWidget);
    expect(find.textContaining('Jan 5'), findsNothing);

    await _pump(
      tester,
      TaskListTile(
        task: _task(due: DateTime(2099, 12, 17)),
        onTap: () {},
      ),
    );
    expect(find.text('Dec 17, 2099'), findsOneWidget);
    expect(find.text('Overdue'), findsNothing);
  });

  testWidgets('marks only open tasks past their due date as overdue', (
    tester,
  ) async {
    final past = DateTime(2020, 3, 2);
    await _pump(
      tester,
      TaskListTile(
        task: _task(due: past),
        showStatus: false,
        onTap: () {},
      ),
    );
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('Created'), findsNothing);

    await _pump(
      tester,
      TaskListTile(
        task: _task(due: past, status: TaskStatus.completed),
        onTap: () {},
      ),
    );
    expect(find.text('Overdue'), findsNothing);
    expect(find.text('Completed'), findsOneWidget);
  });

  testWidgets('shows PR info only for GitHub-backed tasks', (tester) async {
    await _pump(tester, TaskListTile(task: _task(), onTap: () {}));
    expect(find.text('No PR'), findsNothing);

    await _pump(tester, TaskListTile(task: _task(issue: 3), onTap: () {}));
    expect(find.text('No PR'), findsOneWidget);

    await _pump(
      tester,
      TaskListTile(
        task: _task(issue: 3, pr: _pr, assignees: ['a1', 'b2', 'c3']),
        onTap: () {},
      ),
    );
    expect(find.text('#1234'), findsOneWidget);
    expect(find.text('+1'), findsOneWidget);
  });

  testWidgets('status changes only through the text-only menu', (tester) async {
    TaskStatus? moved;
    await _pump(
      tester,
      TaskListTile(
        task: _task(status: TaskStatus.started),
        onTap: () {},
        canEditOrComplete: true,
        canDelete: true,
        onEdit: () {},
        onTransition: (s) => moved = s,
        onDelete: () {},
      ),
    );
    expect(find.byType(IconButton), findsOneWidget);
    expect(find.byIcon(Icons.more_vert), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    for (final label in [
      'Edit',
      'Mark completed',
      'Move to Created',
      'Mark in progress',
      'Delete',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(
      find.descendant(
        of: find.byType(PopupMenuItem<String>),
        matching: find.byType(Icon),
      ),
      findsNothing,
    );

    await tester.tap(find.text('Mark completed'));
    await tester.pumpAndSettle();
    expect(moved, TaskStatus.completed);
  });

  testWidgets('fits a narrow phone in every footer layout', (tester) async {
    for (final assignees in [
      <String>[],
      ['a-very-long-github-username'],
      ['a1', 'b2', 'c3', 'd4'],
    ]) {
      for (final pr in [null, _pr]) {
        await _pump(
          tester,
          TaskListTile(
            task: _task(
              due: DateTime(2020, 12, 28),
              assignees: assignees,
              issue: 3,
              pr: pr,
            ),
            workspaceLabel: 'A long workspace name',
            teamLabel: 'Platform team',
            canEditOrComplete: true,
            onTap: () {},
          ),
          width: 320,
        );
        expect(tester.takeException(), isNull);
      }
    }
  });
}
