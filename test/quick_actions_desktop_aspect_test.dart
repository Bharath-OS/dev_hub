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
  testWidgets('desktop quick action tiles are flatter than phone tiles', (
    tester,
  ) async {
    Future<double> tileHeightAt(Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.appTheme,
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
      final box = tester.renderObject<RenderBox>(
        find.byKey(const Key('quick-action-kanban')),
      );
      return box.size.height;
    }

    final phoneH = await tileHeightAt(const Size(390, 844));
    final desktopH = await tileHeightAt(const Size(1280, 800));
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // At 1280 with 3 columns, aspect 3.2 keeps tiles shorter than phone.
    expect(desktopH, lessThan(phoneH * 1.15));
    expect(desktopH, lessThan(160));
  });
}
