import 'package:material_ui/material_ui.dart';

/// Extra bottom inset so scrollable tab content clears [BottomNavigationBar].
double mainShellScrollBottomPadding(BuildContext context) {
  return kBottomNavigationBarHeight + MediaQuery.paddingOf(context).bottom;
}
