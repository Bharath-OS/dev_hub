import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_kanban_board.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_view_toggle.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

TasksEntity _task(String id, String title, TaskStatus status) {
  return TasksEntity(
    id: id,
    title: title,
    description: '',
    assignees: const [],
    priority: TaskPriority.medium,
    workspaceId: 'ws',
    teamId: 1,
    status: status,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

void main() {
  testWidgets('board shows four columns and places Closed under Completed', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TaskKanbanBoard(
            tasks: [
              _task('1', 'Write brief', TaskStatus.created),
              _task('2', 'Ship fix', TaskStatus.inProgress),
              _task('3', 'Merged work', TaskStatus.closed),
            ],
            canMove: (_) => true,
            onOpen: (_) {},
            onMove: (_, _) {},
          ),
        ),
      ),
    );

    expect(find.text('Created'), findsOneWidget);
    expect(find.text('Started'), findsOneWidget);
    expect(find.text('In Progress'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Closed'), findsNothing);
    expect(find.byKey(const Key('kanban-column-closed')), findsNothing);

    expect(
      find.descendant(
        of: find.byKey(const Key('kanban-column-created')),
        matching: find.text('Write brief'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('kanban-column-inProgress')),
        matching: find.text('Ship fix'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('kanban-column-completed')),
        matching: find.text('Merged work'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('move menu offers only allowed workflow targets', (tester) async {
    TaskStatus? movedTo;
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TaskKanbanBoard(
            tasks: [_task('1', 'Write brief', TaskStatus.created)],
            canMove: (_) => true,
            onOpen: (_) {},
            onMove: (_, target) => movedTo = target,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('kanban-move-1')));
    await tester.pumpAndSettle();

    expect(find.text('Start work'), findsOneWidget);
    expect(find.text('Mark in progress'), findsOneWidget);
    expect(find.text('Mark completed'), findsNothing);
    expect(find.text('Closed'), findsNothing);

    await tester.tap(find.text('Start work'));
    await tester.pumpAndSettle();
    expect(movedTo, TaskStatus.started);
  });

  testWidgets('open pull request blocks completion and explains why', (
    tester,
  ) async {
    TaskStatus? movedTo;
    String? rejected;
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TaskKanbanBoard(
            tasks: [
              TasksEntity(
                id: '2',
                title: 'Ship fix',
                description: '',
                assignees: const [],
                priority: TaskPriority.medium,
                workspaceId: 'ws',
                teamId: 1,
                status: TaskStatus.inProgress,
                createdAt: DateTime.utc(2026, 1, 1),
                linkedPr: const TaskLinkedPr(
                  number: 4,
                  htmlUrl: 'https://github.com/acme/app/pull/4',
                  title: 'Fix',
                  state: 'open',
                  merged: false,
                  authorLogin: 'sam',
                ),
              ),
            ],
            canMove: (_) => true,
            onOpen: (_) {},
            onMove: (_, target) => movedTo = target,
            onRejected: (message) => rejected = message,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('kanban-move-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark completed'));
    await tester.pumpAndSettle();

    expect(movedTo, isNull);
    expect(
      rejected,
      'Close or merge the linked PR to mark this task as complete.',
    );
  });

  testWidgets('board is horizontally scrollable at 360px width', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TaskKanbanBoard(
            tasks: [_task('1', 'Narrow', TaskStatus.created)],
            canMove: (_) => true,
            onOpen: (_) {},
            onMove: (_, _) {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('kanban-board-scroll')), findsOneWidget);
    final scroll = tester.widget<SingleChildScrollView>(
      find.byKey(const Key('kanban-board-scroll')),
    );
    expect(scroll.scrollDirection, Axis.horizontal);
    expect(find.text('Narrow'), findsOneWidget);
  });

  testWidgets('view toggle switches between list and board', (tester) async {
    var board = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TaskViewToggle(
            board: board,
            onChanged: (value) => board = value,
          ),
        ),
      ),
    );

    expect(find.text('List'), findsOneWidget);
    expect(find.text('Kanban'), findsOneWidget);
    await tester.tap(find.byKey(const Key('task-view-kanban')));
    await tester.pump();
    expect(board, isTrue);
  });
}
