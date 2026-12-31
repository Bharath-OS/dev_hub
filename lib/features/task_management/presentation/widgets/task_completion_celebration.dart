import 'dart:math' as math;

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Confetti shown only to the person who just completed a task in the app.
class TaskCompletionCelebration {
  TaskCompletionCelebration._();

  static const overlayKey = Key('task-completion-celebration');

  static void show(BuildContext context) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _ConfettiBurst(
        onFinished: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );
    overlay.insert(entry);
  }
}

class _ConfettiBurst extends StatefulWidget {
  final VoidCallback onFinished;

  const _ConfettiBurst({required this.onFinished});

  @override
  State<_ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<_ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_ConfettiPiece> _pieces;

  @override
  void initState() {
    super.initState();
    final random = math.Random();
    _pieces = List.generate(42, (index) => _ConfettiPiece.random(random, index));
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..forward().whenComplete(widget.onFinished);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            key: TaskCompletionCelebration.overlayKey,
            painter: _ConfettiPainter(
              progress: _controller.value,
              pieces: _pieces,
              colors: [
                AppColors.primary,
                AppColors.successOf(context),
                const Color(0xFFF5B942),
                const Color(0xFFE85D4C),
                const Color(0xFF3D8BFF),
              ],
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _ConfettiPiece {
  final double x;
  final double drift;
  final double size;
  final double spin;
  final double delay;
  final int colorIndex;

  const _ConfettiPiece({
    required this.x,
    required this.drift,
    required this.size,
    required this.spin,
    required this.delay,
    required this.colorIndex,
  });

  factory _ConfettiPiece.random(math.Random random, int index) {
    return _ConfettiPiece(
      x: random.nextDouble(),
      drift: (random.nextDouble() - 0.5) * 0.35,
      size: 6 + random.nextDouble() * 6,
      spin: (random.nextDouble() - 0.5) * 8,
      delay: random.nextDouble() * 0.25,
      colorIndex: index,
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final List<_ConfettiPiece> pieces;
  final List<Color> colors;

  const _ConfettiPainter({
    required this.progress,
    required this.pieces,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final piece in pieces) {
      final local = ((progress - piece.delay) / (1 - piece.delay)).clamp(
        0.0,
        1.0,
      );
      if (local <= 0) continue;
      final fade = local < 0.75 ? 1.0 : (1 - local) / 0.25;
      paint.color = colors[piece.colorIndex % colors.length].withValues(
        alpha: fade.clamp(0.0, 1.0),
      );
      final dx = (piece.x + piece.drift * local) * size.width;
      final dy = -20 + local * (size.height + 40);
      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(piece.spin * local);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: piece.size,
            height: piece.size * 0.45,
          ),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
