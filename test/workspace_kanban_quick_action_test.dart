import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_quick_actions_grid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WorkspaceEntity _workspace() => WorkspaceEntity(
  id: 'ws-1',
  name: 'Alpha Hub',
  orgId: '1',
  githubOrgLogin: 'acme',
  repositoryName: 'acme/app',
  adminId: '42',
);

void main() {
  testWidgets('quick actions expose labeled Kanban board entry', (
    tester,
  ) async {
    var openedKanban = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: WorkspaceQuickActionsGrid(
              workspace: _workspace(),
              onOpenKanban: () => openedKanban = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('quick-action-kanban')), findsOneWidget);
    expect(find.text('Kanban board'), findsOneWidget);
    expect(find.byIcon(Icons.view_kanban_rounded), findsOneWidget);

    await tester.tap(find.byKey(const Key('quick-action-kanban')));
    await tester.pump();
    expect(openedKanban, isTrue);
  });

  testWidgets(
    'quick actions with Kanban tile fit at 390x844 without overflow',
    (tester) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        errors.add(details);
        oldHandler?.call(details);
      };
      addTearDown(() => FlutterError.onError = oldHandler);

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: WorkspaceQuickActionsGrid(
                workspace: _workspace(),
                onOpenKanban: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('quick-action-kanban')), findsOneWidget);
      expect(find.text('Kanban board'), findsOneWidget);
      expect(
        errors.where((e) => e.toString().contains('overflowed')),
        isEmpty,
        reason: 'Quick Actions grid must not overflow at 390px width',
      );
    },
  );

  testWidgets('Kanban quick action shows snackbar when callback missing', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: WorkspaceQuickActionsGrid(workspace: _workspace()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quick-action-kanban')));
    await tester.pump();
    expect(find.textContaining('team'), findsOneWidget);
  });
}
