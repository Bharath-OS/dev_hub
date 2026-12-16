import 'package:dev_hub/features/task_management/presentation/my_tasks_screen.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_app_bar.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_nav_bar.dart';
import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/profile/presentation/profile_screen.dart';
import 'package:dev_hub/features/workspace/presentation/workspace.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class MainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({super.key, required this.navigationShell});

  void _onNavTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        onMenuPressed: () {},
        onSearchPressed: () {},
      ),
      body: navigationShell,
      bottomNavigationBar: CustomNavBar(
        currentIndex: navigationShell.currentIndex,
        onTap: _onNavTap,
      ),
    );
  }
}

class CallsTabPlaceholder extends StatelessWidget {
  const CallsTabPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.call_outlined,
              size: 48,
              color: AppColors.secondary,
            ),
            const SizedBox(height: 16),
            Text(
              'Calls',
              style: AppTextStyles.title.copyWith(
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start calls from a team chat',
              style: AppTextStyles.body.copyWith(
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Branch roots for [StatefulShellRoute].
class HomeWorkspacesTab extends StatelessWidget {
  const HomeWorkspacesTab({super.key});

  @override
  Widget build(BuildContext context) => const WorkspacePage();
}

class HomeTasksTab extends StatelessWidget {
  const HomeTasksTab({super.key});

  @override
  Widget build(BuildContext context) => const MyTasksScreen();
}

class HomeProfileTab extends StatelessWidget {
  const HomeProfileTab({super.key});

  @override
  Widget build(BuildContext context) => const ProfileScreen();
}