import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// 240° dial with the value in the middle. A null [value] shows "—".
class ArcGauge extends StatelessWidget {
  final double? value;
  final double max;
  final String unit;
  final List<Color> colors;

  const ArcGauge({
    super.key,
    required this.value,
    required this.max,
    required this.unit,
    this.colors = const [G5Theme.accent, Color(0xFF5CE1E6)],
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, c) {
          final size = c.biggest.shortestSide;
          return CustomPaint(
            painter: _ArcPainter(
              fraction: value == null ? null : (value! / max).clamp(0.0, 1.0),
              colors: colors,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    child: Text(
                      value == null ? '—' : value!.round().toString(),
                      style: TextStyle(
                        fontSize: size * 0.26,
                        fontWeight: FontWeight.w700,
                        height: 1,
                        color: value == null ? G5Theme.textMuted : Colors.white,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  SizedBox(height: size * 0.03),
                  Text(
                    unit.toUpperCase(),
                    style: TextStyle(
                      fontSize: size * 0.09,
                      letterSpacing: 1.5,
                      color: G5Theme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double? fraction;
  final List<Color> colors;

  _ArcPainter({required this.fraction, required this.colors});

  static const _start = math.pi * 5 / 6; // 150°
  static const _sweep = math.pi * 4 / 3; // 240°

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.075;
    final rect = Offset(stroke, stroke) & Size(size.width - stroke * 2, size.height - stroke * 2);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.07);
    canvas.drawArc(rect, _start, _sweep, false, track);

    // Tick marks every 10%.
    final center = rect.center;
    final r = rect.width / 2;
    final tick = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..strokeWidth = 1.5;
    for (var i = 0; i <= 10; i++) {
      final a = _start + _sweep * i / 10;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(center + dir * (r - stroke * 1.2), center + dir * (r - stroke * 1.8), tick);
    }

    final f = fraction;
    if (f == null || f <= 0) return;
    final value = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: _start,
        endAngle: _start + _sweep,
        colors: colors,
        transform: const GradientRotation(0),
      ).createShader(rect);
    canvas.drawArc(rect, _start, _sweep * f, false, value);

    final end = _start + _sweep * f;
    canvas.drawCircle(
      center + Offset(math.cos(end), math.sin(end)) * r,
      stroke * 0.45,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.fraction != fraction;
}
