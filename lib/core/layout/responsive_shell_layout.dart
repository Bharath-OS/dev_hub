import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

/// Layout breakpoints for phone, tablet, and desktop web QA.
abstract final class ResponsiveShellLayout {
  static const double tabletMinWidth = 600;
  static const double desktopMinWidth = 1100;
  static const double maxContentWidth = 1200;
}

class AppShellNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool useRail;

  const AppShellNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.useRail,
  });

  static const _destinations = [
    (Icons.work_outlined, Icons.work, 'Workspaces'),
    (Icons.check_circle_outline, Icons.check_circle, 'Tasks'),
    (Icons.call_outlined, Icons.call, 'Calls'),
    (Icons.person_outline, Icons.person, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    if (!useRail) {
      return BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: onTap,
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.cardOf(context),
        selectedItemColor: AppColors.surfaceTint,
        unselectedItemColor: AppColors.secondary,
        selectedLabelStyle: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        unselectedLabelStyle: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.normal,
          fontSize: 12,
        ),
        elevation: 0,
        items: [
          for (final d in _destinations)
            BottomNavigationBarItem(
              icon: Icon(d.$1),
              activeIcon: Icon(d.$2),
              label: d.$3,
            ),
        ],
      );
    }

    return NavigationRail(
      selectedIndex: currentIndex,
      onDestinationSelected: onTap,
      backgroundColor: AppColors.cardOf(context),
      selectedIconTheme: IconThemeData(color: AppColors.surfaceTint),
      unselectedIconTheme: IconThemeData(color: AppColors.secondary),
      selectedLabelTextStyle: AppTextStyles.caption.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.surfaceTint,
      ),
      unselectedLabelTextStyle: AppTextStyles.caption.copyWith(
        color: AppColors.secondary,
      ),
      destinations: [
        for (final d in _destinations)
          NavigationRailDestination(
            icon: Icon(d.$1),
            selectedIcon: Icon(d.$2),
            label: Text(d.$3),
          ),
      ],
    );
  }
}

class ResponsiveShellScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final int currentIndex;
  final ValueChanged<int> onNavTap;

  const ResponsiveShellScaffold({
    super.key,
    this.appBar,
    required this.body,
    required this.currentIndex,
    required this.onNavTap,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= ResponsiveShellLayout.tabletMinWidth;
    final constrainedBody = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: width >= ResponsiveShellLayout.desktopMinWidth
              ? ResponsiveShellLayout.maxContentWidth
              : double.infinity,
        ),
        child: body,
      ),
    );

    if (useRail) {
      return Scaffold(
        backgroundColor: AppColors.pageOf(context),
        appBar: appBar,
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppShellNavigation(
              currentIndex: currentIndex,
              onTap: onNavTap,
              useRail: true,
            ),
            const VerticalDivider(width: 1),
            Expanded(child: constrainedBody),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.pageOf(context),
      appBar: appBar,
      body: constrainedBody,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.cardOf(context),
          border: Border(
            top: BorderSide(color: AppColors.borderOf(context), width: 1),
          ),
        ),
        child: AppShellNavigation(
          currentIndex: currentIndex,
          onTap: onNavTap,
          useRail: false,
        ),
      ),
    );
  }
}
