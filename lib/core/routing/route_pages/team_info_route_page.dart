import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/features/teams_management/presentation/pages/team_info_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class TeamInfoRoutePage extends StatelessWidget {
  const TeamInfoRoutePage({super.key});

  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    if (extra is TeamScopedRouteExtra && extra.workspace != null) {
      return TeamInfoScreen(
        team: extra.team,
        workspace: extra.workspace!,
      );
    }
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: Text('Team info unavailable.')),
    );
  }
}