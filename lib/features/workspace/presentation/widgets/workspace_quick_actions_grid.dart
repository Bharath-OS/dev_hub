import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/widgets/workspace_details_widgets/workspace_quick_actions_grid.dart'
    as hub;
import 'package:material_ui/material_ui.dart';

/// Legacy alias — prefer [hub.WorkspaceQuickActionsGrid].
class WorkspaceQuickActionsGrid extends StatelessWidget {
  final WorkspaceEntity workspace;

  const WorkspaceQuickActionsGrid({super.key, required this.workspace});

  @override
  Widget build(BuildContext context) {
    return hub.WorkspaceQuickActionsGrid(workspace: workspace);
  }
}
