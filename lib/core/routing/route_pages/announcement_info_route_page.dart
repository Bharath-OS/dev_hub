import 'package:dev_hub/core/routing/app_route_extras.dart';
import 'package:dev_hub/core/routing/authenticated_user.dart';
import 'package:dev_hub/features/notifications/presentation/providers/notification_providers.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/presentation/pages/announcement_info_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AnnouncementInfoRoutePage extends ConsumerStatefulWidget {
  final String workspaceId;

  const AnnouncementInfoRoutePage({super.key, required this.workspaceId});

  @override
  ConsumerState<AnnouncementInfoRoutePage> createState() =>
      _AnnouncementInfoRoutePageState();
}

class _AnnouncementInfoRoutePageState
    extends ConsumerState<AnnouncementInfoRoutePage> {
  Future<WorkspaceEntity?>? _loadFuture;

  Widget _info(WorkspaceEntity workspace) {
    final user = authenticatedUser(context);
    if (user == null) return const SizedBox.shrink();
    return AnnouncementInfoScreen(
      workspace: workspace,
      githubId: user.githubId.toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    if (extra is WorkspaceScopedRouteExtra) {
      return _info(extra.workspace);
    }

    final resolver = ref.read(notificationDeepLinkResolverProvider);
    _loadFuture ??= resolver.loadWorkspace(widget.workspaceId);
    return FutureBuilder<WorkspaceEntity?>(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final workspace = snapshot.data;
        if (workspace == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Announcement info is unavailable.')),
          );
        }
        return _info(workspace);
      },
    );
  }
}
