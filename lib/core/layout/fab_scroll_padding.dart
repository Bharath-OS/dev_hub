import 'package:dev_hub/core/constants/app_constants.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom inset so a scrollable list clears a [FloatingActionButton].
///
/// Use whenever a FAB sits over a list/grid (Tasks, Milestones, Workspaces,
/// Stakeholders, etc.). Kanban columns use the same height via
/// [AppHeights.fabHeight].
double fabListBottomPadding(
  BuildContext context, {
  bool hasFab = true,
  double extra = 0,
}) {
  final safe = MediaQuery.paddingOf(context).bottom;
  if (!hasFab) return AppSpacing.lg + safe + extra;
  return AppHeights.fabHeight + AppSpacing.md + safe + extra;
}
