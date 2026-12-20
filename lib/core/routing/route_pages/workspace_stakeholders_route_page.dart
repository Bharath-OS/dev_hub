import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/features/stakeholders/presentation/pages/workspace_stakeholders_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class WorkspaceStakeholdersRoutePage extends StatelessWidget {
  const WorkspaceStakeholdersRoutePage({super.key});

  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    if (extra is WorkspaceScopedRouteExtra) {
      return WorkspaceStakeholdersScreen(workspace: extra.workspace);
    }
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: Text('Stakeholders unavailable.')),
    );
  }
}