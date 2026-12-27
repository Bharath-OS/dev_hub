import 'package:dev_hub/core/utils/safe_launch_url.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('safeLaunchUrl shows snackbar for empty and invalid urls', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return Column(
                children: [
                  TextButton(
                    onPressed: () => safeLaunchUrl(context, ''),
                    child: const Text('empty'),
                  ),
                  TextButton(
                    onPressed: () => safeLaunchUrl(context, 'not a url'),
                    child: const Text('invalid'),
                  ),
                  TextButton(
                    onPressed: () => safeLaunchUrl(context, null),
                    child: const Text('null'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('empty'));
    await tester.pump();
    expect(find.text(kCouldNotOpenLinkMessage), findsOneWidget);

    await tester.tap(find.text('invalid'));
    await tester.pump();
    expect(find.text(kCouldNotOpenLinkMessage), findsWidgets);

    await tester.tap(find.text('null'));
    await tester.pump();
    expect(find.text(kCouldNotOpenLinkMessage), findsWidgets);
  });
}
