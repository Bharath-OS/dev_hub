import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';

/// Themed pull-to-refresh wrapper for any screen.
///
/// [child] must be scrollable (e.g. [ListView], [SingleChildScrollView],
/// [CustomScrollView]). Prefer [AlwaysScrollableScrollPhysics] so refresh
/// still works when content is shorter than the viewport.
///
/// Use [DragToRefresh.scrollView] when you only have non-scroll content and
/// want this widget to provide the scroll view.
class DragToRefresh extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;
  final Color? color;
  final Color? backgroundColor;
  final double displacement;
  final double edgeOffset;
  final ScrollNotificationPredicate notificationPredicate;

  const DragToRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.color,
    this.backgroundColor,
    this.displacement = 40,
    this.edgeOffset = 0,
    this.notificationPredicate = defaultScrollNotificationPredicate,
  });

  /// Builds a [SingleChildScrollView] around [child] so short pages can still
  /// pull to refresh.
  factory DragToRefresh.scrollView({
    Key? key,
    required Future<void> Function() onRefresh,
    required Widget child,
    EdgeInsetsGeometry? padding,
    ScrollPhysics? physics,
    Color? color,
    Color? backgroundColor,
    double displacement = 40,
    double edgeOffset = 0,
  }) {
    return DragToRefresh(
      key: key,
      onRefresh: onRefresh,
      color: color,
      backgroundColor: backgroundColor,
      displacement: displacement,
      edgeOffset: edgeOffset,
      child: SingleChildScrollView(
        physics: physics ??
            const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
        padding: padding,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: color ?? AppColors.accentOf(context),
      backgroundColor: backgroundColor ?? AppColors.cardOf(context),
      displacement: displacement,
      edgeOffset: edgeOffset,
      notificationPredicate: notificationPredicate,
      child: child,
    );
  }
}
