import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Decorative waveform bars (seeded per message) with a played-progress tint.
class VoiceWaveform extends StatelessWidget {
  static const int _barCount = 24;

  final String seed;
  final double progress;
  final Color activeColor;
  final Color inactiveColor;

  const VoiceWaveform({
    super.key,
    required this.seed,
    required this.progress,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  Widget build(BuildContext context) {
    final random = math.Random(seed.hashCode);
    final heights = List<double>.generate(
      _barCount,
      (_) => 8 + random.nextInt(21).toDouble(),
    );

    return SizedBox(
      height: 32,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < _barCount; i++)
            Container(
              width: 3,
              height: heights[i],
              decoration: BoxDecoration(
                color: i / _barCount <= progress ? activeColor : inactiveColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}