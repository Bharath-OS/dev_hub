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
  testWidgets('board shows the five current status columns and places cards', (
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
    expect(find.text('Closed'), findsOneWidget);
    expect(find.text('PR opened'), findsNothing);
    expect(find.text('Merged'), findsNothing);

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
        of: find.byKey(const Key('kanban-column-closed')),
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
    expect(find.text('Closed'), findsWidgets);

    await tester.tap(find.text('Start work'));
    await tester.pumpAndSettle();
    expect(movedTo, TaskStatus.started);
  });

  testWidgets('dropping onto Closed is rejected with the merge rule', (
    tester,
  ) async {
    String? rejected;
    TaskStatus? movedTo;
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TaskKanbanBoard(
            tasks: [_task('1', 'Write brief', TaskStatus.inProgress)],
            canMove: (_) => true,
            onOpen: (_) {},
            onMove: (_, target) => movedTo = target,
            onRejected: (message) => rejected = message,
          ),
        ),
      ),
    );

    final card = tester.getCenter(find.byKey(const Key('kanban-card-1')));
    final closed = tester.getCenter(
      find.byKey(const Key('kanban-column-closed')),
    );
    final gesture = await tester.startGesture(card);
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(closed);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(movedTo, isNull);
    expect(rejected, contains('pull request'));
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

    final horizontalList = find.byWidgetPredicate(
      (widget) =>
          widget is ListView && widget.scrollDirection == Axis.horizontal,
    );
    expect(horizontalList, findsOneWidget);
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
