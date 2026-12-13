import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/features/workspace/presentation/workspace_info_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class WorkspaceInfoRoutePage extends StatelessWidget {
  const WorkspaceInfoRoutePage({super.key});

  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    if (extra is WorkspaceScopedRouteExtra) {
      return WorkspaceInfoScreen(workspace: extra.workspace);
    }
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: Text('Workspace info unavailable.')),
    );
  }
}