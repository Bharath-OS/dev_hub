import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/kanban_board.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_kanban_board.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TasksEntity _task(String id, TaskStatus status) {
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
  );
}

Finder _column(TaskStatus status) =>
    find.byKey(Key('kanban-column-${status.name}'));

void main() {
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

  test('KanbanBoard has no Closed column and maps Closed into Completed', () {
    expect(KanbanBoard.columns, isNot(contains(TaskStatus.closed)));
    expect(KanbanBoard.columnFor(TaskStatus.closed), TaskStatus.completed);
  });
}
