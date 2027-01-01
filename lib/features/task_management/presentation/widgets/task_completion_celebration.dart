import 'package:material_ui/material_ui.dart';
import 'package:lottie/lottie.dart';

/// Confetti shown to the person who just completed a task or milestone.
class TaskCompletionCelebration {
  TaskCompletionCelebration._();

  static const overlayKey = Key('task-completion-celebration');
  static const assetPath =
      'assets/lottie_animation_files/confetti_animation.json';

  static OverlayEntry? _current;

  static void show(BuildContext context) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _dismissCurrent();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _LottieConfetti(
        onFinished: () {
          if (!identical(_current, entry)) return;
          _dismissCurrent();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }

  static void _dismissCurrent() {
    final entry = _current;
    _current = null;
    if (entry != null && entry.mounted) entry.remove();
  }
}

class _LottieConfetti extends StatefulWidget {
  final VoidCallback onFinished;

  const _LottieConfetti({required this.onFinished});

  @override
  State<_LottieConfetti> createState() => _LottieConfettiState();
}

class _LottieConfettiState extends State<_LottieConfetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Lottie.asset(
        TaskCompletionCelebration.assetPath,
        key: TaskCompletionCelebration.overlayKey,
        controller: _controller,
        fit: BoxFit.cover,
        repeat: false,
        onLoaded: (composition) {
          _controller
            ..duration = composition.duration
            ..forward().whenComplete(_finish);
        },
        errorBuilder: (context, error, stackTrace) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
          return const SizedBox.expand();
        },
      ),
    );
  }
}
