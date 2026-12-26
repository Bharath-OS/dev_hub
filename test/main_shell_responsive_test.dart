import 'package:dev_hub/core/layout/responsive_shell_layout.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _shell(double width) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(size: Size(width, 900)),
      child: ResponsiveShellScaffold(
        body: ListView(
          children: [Text('Content', style: AppTextStyles.bodyMedium)],
        ),
        currentIndex: 0,
        onNavTap: (_) {},
      ),
    ),
  );
}

void main() {
  testWidgets('phone width uses bottom navigation', (tester) async {
    await tester.pumpWidget(_shell(390));
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('tablet width uses navigation rail', (tester) async {
    await tester.pumpWidget(_shell(768));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);
  });

  testWidgets('desktop width has no horizontal overflow', (tester) async {
    await tester.pumpWidget(_shell(1280));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationRail), findsOneWidget);
  });
}
