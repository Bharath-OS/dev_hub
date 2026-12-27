import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter_chips.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

TasksEntity _task(TaskStatus status, {DateTime? due, String? id}) {
  return TasksEntity(
    id: id ?? status.name,
    title: status.name,
    description: '',
    assignees: const [],
    priority: TaskPriority.medium,
    workspaceId: 'ws',
    teamId: 1,
    status: status,
    createdAt: DateTime.utc(2026, 1, 1),
    dueDate: due,
  );
}

void main() {
  testWidgets('filter chips scroll horizontally at 360px width', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final tasks = [
      _task(TaskStatus.created),
      _task(TaskStatus.completed),
      _task(TaskStatus.inProgress, due: yesterday),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TaskStatusFilterChips(
            selected: TaskListFilter.all,
            tasks: tasks,
            onSelected: (_) {},
          ),
        ),
      ),
    );

    final scrollView = find.byType(SingleChildScrollView);
    expect(scrollView, findsOneWidget);
    final scrollable = tester.widget<SingleChildScrollView>(scrollView);
    expect(scrollable.scrollDirection, Axis.horizontal);

    expect(find.textContaining('All ·'), findsOneWidget);
    expect(find.textContaining('Overdue ·'), findsOneWidget);
  });

  testWidgets(
    'counts include legacy Closed under Completed and selected style',
    (tester) async {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final tasks = [
        _task(TaskStatus.created, id: 'a'),
        _task(TaskStatus.completed, id: 'b'),
        _task(TaskStatus.closed, id: 'c'),
        _task(TaskStatus.inProgress, due: yesterday, id: 'd'),
      ];

      TaskListFilter selected = TaskListFilter.all;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return TaskStatusFilterChips(
                  selected: selected,
                  tasks: tasks,
                  onSelected: (f) => setState(() => selected = f),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('All · 4'), findsOneWidget);
      expect(find.text('Open · 2'), findsOneWidget);
      expect(find.text('Completed · 2'), findsOneWidget);
      expect(find.text('Overdue · 1'), findsOneWidget);

      await tester.tap(find.text('Completed · 2'));
      await tester.pump();

      final completedChip = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('Completed · 2'),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = completedChip.decoration! as BoxDecoration;
      expect(decoration.color, AppColors.primaryContainer);
    },
  );
}
