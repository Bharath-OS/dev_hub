import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/kanban_board.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_kanban_board.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter_chips.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_view_toggle.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TasksEntity _task(String id, TaskStatus status, {DateTime? dueDate}) {
  return TasksEntity(
    id: id,
    title: id,
    description: '',
    assignees: const [],
    priority: TaskPriority.medium,
    workspaceId: 'ws',
    teamId: 1,
    status: status,
    createdAt: DateTime.utc(2026, 1, 1),
    dueDate: dueDate,
  );
}

/// Mirrors Tasks screen wiring: List filters; Kanban scroll-highlights.
class _FilterableTasksHarness extends StatefulWidget {
  const _FilterableTasksHarness({required this.tasks});

  final List<TasksEntity> tasks;

  @override
  State<_FilterableTasksHarness> createState() =>
      _FilterableTasksHarnessState();
}

class _FilterableTasksHarnessState extends State<_FilterableTasksHarness> {
  TaskListFilter _filter = TaskListFilter.all;
  bool _boardView = true;
  String? _snackbar;

  @override
  Widget build(BuildContext context) {
    final listFiltered = applyTaskFilters(
      tasks: widget.tasks,
      statusFilter: _filter,
    );

    return MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            TaskViewToggle(
              board: _boardView,
              onChanged: (board) => setState(() => _boardView = board),
            ),
            TaskStatusFilterChips(
              selected: _filter,
              tasks: widget.tasks,
              onSelected: (filter) => setState(() {
                _filter = filter;
                // Mirror tasks screens: leave Overdue clears the empty hint.
                if (filter != TaskListFilter.overdue) {
                  _snackbar = null;
                }
              }),
            ),
            if (_snackbar != null)
              Text(key: const Key('overdue-empty-hint'), _snackbar!),
            Expanded(
              child: _boardView
                  ? TaskKanbanBoard(
                      tasks: widget.tasks,
                      focusFilter: _filter,
                      canMove: (_) => true,
                      onOpen: (_) {},
                      onMove: (_, _) {},
                      onOverdueEmpty: () =>
                          setState(() => _snackbar = 'No overdue tasks'),
                    )
                  : listFiltered.isEmpty
                  ? const Center(
                      key: Key('filtered-empty'),
                      child: Text('No matching tasks'),
                    )
                  : ListView(
                      children: [
                        for (final task in listFiltered)
                          ListTile(
                            key: Key('list-task-${task.id}'),
                            title: Text(task.title),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

Finder _column(TaskStatus status) =>
    find.byKey(Key('kanban-column-${status.name}'));

Container _columnContainer(WidgetTester tester, TaskStatus status) {
  return tester.widget<Container>(_column(status));
}

bool _columnHighlighted(WidgetTester tester, TaskStatus status) {
  final decoration =
      _columnContainer(tester, status).decoration! as BoxDecoration;
  final border = decoration.border! as Border;
  return border.top.width >= 2 &&
      border.top.color == AppColors.accentOf(tester.element(_column(status)));
}

void main() {
  final today = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  final yesterday = today.subtract(const Duration(days: 1));
  final tomorrow = today.add(const Duration(days: 1));

  final tasks = [
    _task('created', TaskStatus.created),
    _task('started', TaskStatus.started, dueDate: tomorrow),
    _task('progress', TaskStatus.inProgress, dueDate: yesterday),
    _task('completed', TaskStatus.completed),
    _task('legacy-closed', TaskStatus.closed),
    _task('due-today', TaskStatus.created, dueDate: today),
  ];

  Future<void> expectAllKanbanCardsPresent(WidgetTester tester) async {
    for (final task in tasks) {
      expect(
        find.byKey(Key('kanban-card-${task.id}')),
        findsOneWidget,
        reason: '${task.id} must stay on the board',
      );
    }
    expect(find.text('Closed'), findsNothing);
    expect(find.byKey(const Key('kanban-column-closed')), findsNothing);
  }

  testWidgets('Kanban chips never hide tasks; Closed lives under Completed', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1600, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_FilterableTasksHarness(tasks: tasks));
    await tester.pumpAndSettle();

    await expectAllKanbanCardsPresent(tester);
    expect(
      find.descendant(
        of: _column(TaskStatus.completed),
        matching: find.byKey(const Key('kanban-card-legacy-closed')),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Completed · 2'), findsOneWidget);

    for (final label in ['Open ·', 'Completed ·', 'Overdue ·', 'All ·']) {
      await tester.tap(find.textContaining(label));
      await tester.pumpAndSettle();
      await expectAllKanbanCardsPresent(tester);
    }
  });

  testWidgets('each chip highlights the right columns or overdue cards', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1600, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_FilterableTasksHarness(tasks: tasks));
    await tester.pumpAndSettle();

    expect(_columnHighlighted(tester, TaskStatus.created), isFalse);
    expect(_columnHighlighted(tester, TaskStatus.completed), isFalse);

    await tester.tap(find.textContaining('Open ·'));
    await tester.pumpAndSettle();
    expect(_columnHighlighted(tester, TaskStatus.created), isTrue);
    expect(_columnHighlighted(tester, TaskStatus.started), isTrue);
    expect(_columnHighlighted(tester, TaskStatus.inProgress), isTrue);
    expect(_columnHighlighted(tester, TaskStatus.completed), isFalse);

    await tester.tap(find.textContaining('Completed ·'));
    await tester.pumpAndSettle();
    expect(_columnHighlighted(tester, TaskStatus.created), isFalse);
    expect(_columnHighlighted(tester, TaskStatus.completed), isTrue);

    await tester.tap(find.textContaining('Overdue ·'));
    await tester.pumpAndSettle();
    expect(_columnHighlighted(tester, TaskStatus.created), isFalse);
    expect(_columnHighlighted(tester, TaskStatus.inProgress), isFalse);
    final overdueCard = tester.widget<Material>(
      find.byKey(const Key('kanban-card-progress')),
    );
    expect(overdueCard.color, AppColors.warningContainer);

    await tester.tap(find.textContaining('All ·'));
    await tester.pumpAndSettle();
    expect(_columnHighlighted(tester, TaskStatus.created), isFalse);
    expect(_columnHighlighted(tester, TaskStatus.completed), isFalse);
  });

  testWidgets('Completed chip scrolls Completed into view on phone width', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_FilterableTasksHarness(tasks: tasks));
    await tester.pumpAndSettle();

    final scrollable = find.byKey(const Key('kanban-board-scroll'));
    expect(scrollable, findsOneWidget);

    // Completed starts off-screen on a phone-width board.
    final before = tester.getRect(_column(TaskStatus.completed));
    expect(before.left >= 360, isTrue);

    // Chip row is also horizontal — bring Completed into hit-test range.
    final completedChip = find.textContaining('Completed ·');
    await tester.ensureVisible(completedChip);
    await tester.pumpAndSettle();
    await tester.tap(completedChip);
    await tester.pumpAndSettle();

    final after = tester.getRect(_column(TaskStatus.completed));
    expect(after.left < 360, isTrue);
    expect(after.left < before.left, isTrue);
    expect(_columnHighlighted(tester, TaskStatus.completed), isTrue);
    await expectAllKanbanCardsPresent(tester);
  });

  testWidgets('Overdue with no matches shows empty hint without hiding tasks', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final noOverdue = [
      _task('a', TaskStatus.created, dueDate: today),
      _task('b', TaskStatus.completed, dueDate: yesterday),
    ];
    await tester.pumpWidget(_FilterableTasksHarness(tasks: noOverdue));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Overdue ·'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('overdue-empty-hint')), findsOneWidget);
    expect(find.byKey(const Key('kanban-card-a')), findsOneWidget);
    expect(find.byKey(const Key('kanban-card-b')), findsOneWidget);
  });

  testWidgets('tapping All clears the No overdue tasks hint', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final noOverdue = [
      _task('a', TaskStatus.created, dueDate: today),
      _task('b', TaskStatus.completed, dueDate: yesterday),
    ];
    await tester.pumpWidget(_FilterableTasksHarness(tasks: noOverdue));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Overdue ·'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('overdue-empty-hint')), findsOneWidget);
    expect(find.text('No overdue tasks'), findsOneWidget);

    await tester.tap(find.textContaining('All ·'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('overdue-empty-hint')), findsNothing);
    expect(find.text('No overdue tasks'), findsNothing);
  });

  testWidgets(
    'Open scrolls to In Progress when that is the first open column with cards',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final onlyProgress = [
        _task('progress-only', TaskStatus.inProgress),
        _task('done', TaskStatus.completed),
      ];
      await tester.pumpWidget(_FilterableTasksHarness(tasks: onlyProgress));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.textContaining('Open ·'));
      await tester.tap(find.textContaining('Open ·'));
      await tester.pumpAndSettle();

      expect(_columnHighlighted(tester, TaskStatus.created), isTrue);
      expect(_columnHighlighted(tester, TaskStatus.started), isTrue);
      expect(_columnHighlighted(tester, TaskStatus.inProgress), isTrue);
      expect(_columnHighlighted(tester, TaskStatus.completed), isFalse);

      final progressRect = tester.getRect(_column(TaskStatus.inProgress));
      expect(progressRect.left < 360, isTrue);
      expect(progressRect.left >= 0, isTrue);
    },
  );

  testWidgets('Kanban column lists reserve FAB-height bottom padding', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {},
            label: const Text('Create Task'),
          ),
          body: TaskKanbanBoard(
            tasks: [
              for (var i = 0; i < 8; i++) _task('card-$i', TaskStatus.created),
            ],
            canMove: (_) => true,
            onOpen: (_) {},
            onMove: (_, _) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final listViews = tester.widgetList<ListView>(
      find.descendant(
        of: _column(TaskStatus.created),
        matching: find.byType(ListView),
      ),
    );
    expect(listViews, isNotEmpty);
    final padding = listViews.first.padding!.resolve(TextDirection.ltr);
    expect(
      padding.bottom,
      greaterThanOrEqualTo(AppHeights.fabHeight + AppSpacing.md),
    );
  });

  testWidgets('List view still filters; chip selection persists across views', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_FilterableTasksHarness(tasks: tasks));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Completed ·'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('task-view-list')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('list-task-completed')), findsOneWidget);
    expect(find.byKey(const Key('list-task-legacy-closed')), findsOneWidget);
    expect(find.byKey(const Key('list-task-created')), findsNothing);

    await tester.tap(find.byKey(const Key('task-view-kanban')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('kanban-card-created')), findsOneWidget);
    expect(find.byKey(const Key('kanban-card-legacy-closed')), findsOneWidget);
    expect(_columnHighlighted(tester, TaskStatus.completed), isTrue);
  });

  test('KanbanBoard has no Closed column and maps Closed into Completed', () {
    expect(KanbanBoard.columns, isNot(contains(TaskStatus.closed)));
    expect(KanbanBoard.columnFor(TaskStatus.closed), TaskStatus.completed);
  });
}
