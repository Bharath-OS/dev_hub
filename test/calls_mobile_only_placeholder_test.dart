import 'package:dev_hub/features/calls/presentation/widgets/calls_mobile_only_placeholder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('placeholder fits narrow width without overflow', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CallsMobileOnlyPlaceholder()),
    );
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Calls are available in the mobile app'), findsOneWidget);
  });
}
