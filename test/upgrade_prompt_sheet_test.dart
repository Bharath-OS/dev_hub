import 'package:dev_hub/features/subscription/presentation/widgets/upgrade_prompt_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows friendly upgrade copy', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: UpgradePromptSheet(),
        ),
      ),
    );
    expect(find.textContaining('3 workspaces'), findsOneWidget);
    expect(find.text('View Pro plan'), findsOneWidget);
  });
}