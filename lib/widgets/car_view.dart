import 'package:material_ui/material_ui.dart';

/// Top view of a hatchback on the road. The lane markings scroll while the
/// car is moving.
class CarView extends StatefulWidget {
  final bool moving;

  const CarView({super.key, required this.moving});

  @override
  State<CarView> createState() => _CarViewState();
}

class _CarViewState extends State<CarView> with SingleTickerProviderStateMixin {
  late final AnimationController _road = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(CarView old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.moving && !_road.isAnimating) {
      _road.repeat();
    } else if (!widget.moving && _road.isAnimating) {
      _road.stop();
    }
  }

  @override
  void dispose() {
    _road.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: AnimatedBuilder(
      animation: _road,
      builder: (context, _) =>
          CustomPaint(painter: _RoadPainter(_road.value), child: const SizedBox.expand()),
    ),
  );
}

class _RoadPainter extends CustomPainter {
  final double phase;

  _RoadPainter(this.phase);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Asphalt.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A1D22), Color(0xFF2A2E35), Color(0xFF1A1D22)],
        ).createShader(Offset.zero & size),
    );

    // Edge lines, slightly converging towards the top.
    final edge = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = w * 0.012
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.17, 0), Offset(w * 0.06, h), edge);
    canvas.drawLine(Offset(w * 0.83, 0), Offset(w * 0.94, h), edge);

    // Dashed center lines that scroll down.
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = w * 0.008;
    final period = h / 5;
    for (final x in [w * 0.5]) {
      for (var y = -period + phase * period; y < h; y += period) {
        canvas.drawLine(Offset(x, y), Offset(x, y + period * 0.45), dash);
      }
    }

    _paintCar(canvas, size);
  }

  void _paintCar(Canvas canvas, Size size) {
    final carH = size.height * 0.78;
    final carW = (carH * 0.46).clamp(0, size.width * 0.42).toDouble();
    final left = (size.width - carW) / 2;
    final top = (size.height - carH) / 2;
    final car = Rect.fromLTWH(left, top, carW, carH);
    double x(double f) => left + carW * f;
    double y(double f) => top + carH * f;

    // Shadow.
    canvas.drawRRect(
      RRect.fromRectAndRadius(car.inflate(carW * 0.05), Radius.circular(carW * 0.3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.6)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, carW * 0.08),
    );

    // Mirrors.
    final mirror = Paint()..color = const Color(0xFF8A9099);
    canvas.drawOval(Rect.fromLTWH(x(-0.09), y(0.3), carW * 0.14, carH * 0.045), mirror);
    canvas.drawOval(Rect.fromLTWH(x(0.95), y(0.3), carW * 0.14, carH * 0.045), mirror);

    // Body: metallic silver.
    final body = RRect.fromRectAndCorners(
      car,
      topLeft: Radius.elliptical(carW * 0.38, carH * 0.13),
      topRight: Radius.elliptical(carW * 0.38, carH * 0.13),
      bottomLeft: Radius.elliptical(carW * 0.3, carH * 0.08),
      bottomRight: Radius.elliptical(carW * 0.3, carH * 0.08),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF6E747C),
            Color(0xFFD5D9DE),
            Color(0xFFE9ECEF),
            Color(0xFFD5D9DE),
            Color(0xFF6E747C),
          ],
          stops: [0, 0.25, 0.5, 0.75, 1],
        ).createShader(car),
    );

    // Hood creases.
    final crease = Paint()
      ..color = Colors.black.withValues(alpha: 0.12)
      ..strokeWidth = carW * 0.015;
    canvas.drawLine(Offset(x(0.3), y(0.05)), Offset(x(0.32), y(0.26)), crease);
    canvas.drawLine(Offset(x(0.7), y(0.05)), Offset(x(0.68), y(0.26)), crease);

    final glass = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF2B3440), Color(0xFF0E1218)],
      ).createShader(car);

    // Windshield.
    canvas.drawPath(
      Path()
        ..moveTo(x(0.12), y(0.42))
        ..quadraticBezierTo(x(0.5), y(0.25), x(0.88), y(0.42))
        ..lineTo(x(0.8), y(0.5))
        ..quadraticBezierTo(x(0.5), y(0.45), x(0.2), y(0.5))
        ..close(),
      glass,
    );

    // Roof.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(x(0.19), y(0.5), x(0.81), y(0.8)),
        Radius.circular(carW * 0.1),
      ),
      Paint()..color = const Color(0xFFC4C9CF),
    );

    // Side windows.
    final side = Paint()..color = const Color(0xFF1A2028);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(x(0.09), y(0.5), x(0.17), y(0.8)),
        Radius.circular(carW * 0.04),
      ),
      side,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(x(0.83), y(0.5), x(0.91), y(0.8)),
        Radius.circular(carW * 0.04),
      ),
      side,
    );

    // Rear window (hatch).
    canvas.drawPath(
      Path()
        ..moveTo(x(0.2), y(0.81))
        ..lineTo(x(0.8), y(0.81))
        ..lineTo(x(0.86), y(0.9))
        ..quadraticBezierTo(x(0.5), y(0.93), x(0.14), y(0.9))
        ..close(),
      glass,
    );

    // Headlights and taillights.
    final head = Paint()..color = const Color(0xFFF4F8FF);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x(0.08), y(0.025), carW * 0.2, carH * 0.03),
        Radius.circular(carW),
      ),
      head,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x(0.72), y(0.025), carW * 0.2, carH * 0.03),
        Radius.circular(carW),
      ),
      head,
    );
    final tail = Paint()..color = const Color(0xFFE0333A);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x(0.06), y(0.955), carW * 0.2, carH * 0.025),
        Radius.circular(carW),
      ),
      tail,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x(0.74), y(0.955), carW * 0.2, carH * 0.025),
        Radius.circular(carW),
      ),
      tail,
    );
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.phase != phase;
}
