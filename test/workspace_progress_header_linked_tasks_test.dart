import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_progress_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpHeader(
    WidgetTester tester, {
    required Size size,
    required ThemeData theme,
    required WorkspaceProgressHeader header,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(body: header),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    for (final dark in [false, true]) {
      final label = '${size.width.toInt()} ${dark ? 'dark' : 'light'}';

      testWidgets('0 linked tasks shows No linked tasks yet ($label)', (
        tester,
      ) async {
        await pumpHeader(
          tester,
          size: size,
          theme: dark ? AppTheme.darkTheme : AppTheme.appTheme,
          header: const WorkspaceProgressHeader(
            hasMilestone: true,
            milestoneName: 'MVP',
            progress: 0,
            remainingTasks: 0,
            linkedTaskCount: 0,
          ),
        );
        expect(find.text('No linked tasks yet'), findsOneWidget);
        expect(find.text('0%'), findsNothing);
        expect(find.text('All linked issues completed'), findsNothing);
      });

      testWidgets('all done with linked tasks shows completed copy ($label)', (
        tester,
      ) async {
        await pumpHeader(
          tester,
          size: size,
          theme: dark ? AppTheme.darkTheme : AppTheme.appTheme,
          header: const WorkspaceProgressHeader(
            hasMilestone: true,
            milestoneName: 'MVP',
            progress: 1,
            remainingTasks: 0,
            linkedTaskCount: 3,
          ),
        );
        expect(find.text('All linked issues completed'), findsOneWidget);
        expect(find.text('100%'), findsOneWidget);
      });
    }
  }
}
