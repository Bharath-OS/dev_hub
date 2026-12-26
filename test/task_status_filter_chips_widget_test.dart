import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter.dart';
import 'package:dev_hub/features/task_management/presentation/widgets/task_status_filter_chips.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

TasksEntity _task(TaskStatus status, {DateTime? due}) {
  return TasksEntity(
    id: status.name,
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
}
