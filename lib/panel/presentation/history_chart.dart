import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class HistoryChart extends StatelessWidget {
  const HistoryChart({super.key, required this.samples});
  final List<double?> samples;

  @override
  Widget build(BuildContext context) {
    final valid = samples.whereType<double>();
    final low = valid.fold(30.0, math.min).floorToDouble();
    final high = valid.fold(40.0, math.max).ceilToDouble();
    final colors = Theme.of(context).colorScheme;
    final axis = TextStyle(fontSize: 12, color: colors.onSurfaceVariant);
    return Semantics(
      label: valid.isEmpty ? 'Noch keine Messwerte im Temperaturverlauf.' : 'Temperaturverlauf der letzten 60 Sekunden. Messlücken sind unterbrochen.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${high.round()}°', style: axis),
                    Text('${low.round()}°', style: axis),
                  ],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _ChartPainter(samples, low, high, colors),
                      child: Center(
                        child: valid.isEmpty
                            ? Text('Warte auf Messwerte …', style: axis)
                            : null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 30),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('−60 s', style: axis),
                Text('−30 s', style: axis),
                Text('Jetzt', style: axis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter(this.samples, this.low, this.high, this.colors);
  final List<double?> samples;
  final double low;
  final double high;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 4.0;
    final width = math.max(0.0, size.width - 2 * inset);
    final height = math.max(0.0, size.height - 2 * inset);
    double y(double value) => (high - value) / (high - low) * height + inset;

    final grid = Paint()..color = colors.outlineVariant;
    for (final fraction in [0.0, .25, .5, .75, 1.0]) {
      final x = inset + width * fraction;
      canvas.drawLine(Offset(x, inset), Offset(x, inset + height), grid);
    }

    final resetGuide = Paint()
      ..color = colors.onSurfaceVariant.withValues(alpha: .44);
    final alarmGuide = Paint()..color = colors.primary.withValues(alpha: .54);
    for (final (threshold, guide) in [(33.0, resetGuide), (35.0, alarmGuide)]) {
      for (var x = inset; x < inset + width; x += 8) {
        canvas.drawLine(
          Offset(x, y(threshold)),
          Offset(math.min(x + 4, inset + width), y(threshold)),
          guide,
        );
      }
    }

    final line = Paint()
      ..color = colors.primary
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    Offset? previous;
    for (var index = 0; index < samples.length; index++) {
      final sample = samples[index];
      if (sample == null) {
        previous = null;
        continue;
      }
      final point = Offset(
        inset + width * (60 - samples.length + index) / 59,
        y(sample),
      );
      if (previous != null) canvas.drawLine(previous, point, line);
      canvas.drawCircle(point, 2, line);
      previous = point;
    }
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) =>
      oldDelegate.samples != samples ||
      oldDelegate.low != low ||
      oldDelegate.high != high ||
      oldDelegate.colors != colors;
}
