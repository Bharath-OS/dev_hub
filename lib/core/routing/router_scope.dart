import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class RouterScope extends InheritedWidget {
  final GoRouter router;

  const RouterScope({
    super.key,
    required this.router,
    required super.child,
  });

  static GoRouter of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<RouterScope>();
    assert(scope != null, 'RouterScope not found');
    return scope!.router;
  }

  @override
  bool updateShouldNotify(RouterScope oldWidget) =>
      oldWidget.router != router;
}