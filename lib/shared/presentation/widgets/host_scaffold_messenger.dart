import 'package:material_ui/material_ui.dart';

/// Provides the **host** [ScaffoldMessengerState] captured when a modal sheet
/// opens, so success snackbars can outlive the sheet's isolated messenger.
class HostScaffoldMessenger extends InheritedWidget {
  final ScaffoldMessengerState messenger;

  const HostScaffoldMessenger({
    super.key,
    required this.messenger,
    required super.child,
  });

  static ScaffoldMessengerState? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<HostScaffoldMessenger>()
        ?.messenger;
  }

  static ScaffoldMessengerState of(BuildContext context) {
    final messenger = maybeOf(context);
    assert(messenger != null, 'HostScaffoldMessenger not found in context');
    return messenger!;
  }

  @override
  bool updateShouldNotify(HostScaffoldMessenger oldWidget) =>
      messenger != oldWidget.messenger;
}
