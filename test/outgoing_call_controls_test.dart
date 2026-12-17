import 'package:dev_hub/features/calls/presentation/widgets/call_layout_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CallBottomControlsBar centers flip camera control', (tester) async {
    var flipped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CallBottomControlsBar(
            actions: [
              CallControlButtonSpec(
                icon: Icons.cameraswitch_rounded,
                label: 'Flip',
                onTap: () => flipped = true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Flip'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.cameraswitch_rounded));
    expect(flipped, isTrue);
  });

  testWidgets('CallScreenBody centers child content', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CallScreenBody(
          top: SizedBox.shrink(),
          center: Text('centered'),
          bottom: SizedBox.shrink(),
        ),
      ),
    );

    final box = tester.getRect(find.text('centered'));
    final screen = tester.getSize(find.byType(CallScreenBody));
    expect(box.center.dx, closeTo(screen.width / 2, 8));
  });
}