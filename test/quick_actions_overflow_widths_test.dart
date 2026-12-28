import 'package:dev_hub/core/constants/theme.dart';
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
  for (final width in const [600.0, 800.0, 900.0, 960.0, 1280.0]) {
    testWidgets('Quick Actions fit without overflow at ${width.toInt()}', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.appTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: WorkspaceQuickActionsGrid(
                  workspace: _workspace(),
                  onOpenKanban: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('quick-action-kanban')), findsOneWidget);
    });
  }
}
