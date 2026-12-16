import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/features/milestone/presentation/milestone_list_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class WorkspaceMilestonesRoutePage extends StatelessWidget {
  const WorkspaceMilestonesRoutePage({super.key});

  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    if (extra is WorkspaceScopedRouteExtra) {
      return MilestoneListScreen(workspace: extra.workspace);
    }
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: Text('Milestones unavailable.')),
    );
  }
}