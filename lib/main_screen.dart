import 'package:dev_hub/features/task_management/presentation/my_tasks_screen.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_app_bar.dart';
import 'package:dev_hub/shared/presentation/widgets/custom_nav_bar.dart';
import 'package:dev_hub/features/notifications/presentation/widgets/notification_host.dart';
import 'package:material_ui/material_ui.dart';
import 'core/constants/app_colors.dart';
import 'features/calls/presentation/screens/calls_tab_host.dart';
import 'features/profile/presentation/profile_screen.dart';
import 'features/workspace/presentation/workspace.dart';

class MainClass extends StatefulWidget {
  const MainClass({super.key});

  @override
  State<StatefulWidget> createState() => _MainClassState();
}

class _MainClassState extends State<MainClass> {
  int _currentNavIndex = 0;

  static const List<Widget> _screens = [
    WorkspacePage(),
    MyTasksScreen(),
    CallsTabHost(),
    ProfileScreen(),
  ];

  void _onNavTap(int index) {
    setState(() {
      _currentNavIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return NotificationHost(
      child: Scaffold(
        backgroundColor: AppColors.pageOf(context),
        appBar: CustomAppBar(onMenuPressed: () {}, onSearchPressed: () {}),
        body: IndexedStack(index: _currentNavIndex, children: _screens),
        bottomNavigationBar: CustomNavBar(
          currentIndex: _currentNavIndex,
          onTap: _onNavTap,
        ),
      ),
    );
  }
}
