import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/widgets/choose_org_widgets/org_dropdown_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('renders organization role separator without mojibake at narrow width',
      (tester) async {
  final orgs = [
    GitHubOrgInfo(
      id: '1',
      login: 'acme',
      avatarUrl: '',
      role: 'admin',
      state: 'active',
    ),
  ];

  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: OrgDropdownSelector(
          organizations: orgs,
          selectedOrg: orgs.first,
          onChanged: (_) {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  expect(find.textContaining('Role: admin'), findsWidgets);
  expect(find.textContaining('â€¢'), findsNothing);
  });
}