import 'package:dev_hub/core/constants/theme.dart';
import 'package:dev_hub/features/milestone/presentation/create_edit_milestone_sheet.dart';
import 'package:dev_hub/features/milestone/providers/milestones_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeMilestonesNotifier extends MilestonesNotifier {
  _FakeMilestonesNotifier(super.workspaceId);

  @override
  MilestonesState build() => const MilestonesState();
}

void main() {
  Future<void> pumpSheet(WidgetTester tester, {required Size size}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          milestonesProvider.overrideWith2(_FakeMilestonesNotifier.new),
        ],
        child: MaterialApp(
          theme: AppTheme.appTheme,
          darkTheme: AppTheme.darkTheme,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: CreateEditMilestoneSheet(
                workspaceId: 'ws',
                owner: 'acme',
                repo: 'app',
                createdBy: 'owner',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets(
      'empty title shows Title is required at ${size.width.toInt()}',
      (tester) async {
        await pumpSheet(tester, size: size);
        await tester.tap(find.widgetWithText(FilledButton, 'Create milestone'));
        await tester.pumpAndSettle();
        expect(find.text('Title is required'), findsOneWidget);
      },
    );
  }
}
