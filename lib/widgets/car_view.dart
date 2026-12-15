import 'package:material_ui/material_ui.dart';

/// Top view of the car on the road. The lane markings scroll while the car
/// is moving.
class CarView extends StatefulWidget {
  final bool moving;

  const CarView({super.key, required this.moving});

  /// Car picture with a transparent background, front facing up.
  static const asset = 'assets/car_top.png';
  static const _aspect = 291 / 544; // width / height of the asset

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
    child: Stack(
      fit: StackFit.expand,
      children: [
        AnimatedBuilder(
          animation: _road,
          builder: (context, _) => CustomPaint(painter: _RoadPainter(_road.value)),
        ),
        Center(
          child: FractionallySizedBox(
            heightFactor: 0.86,
            child: AspectRatio(
              aspectRatio: CarView._aspect,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Soft shadow under the car.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(40),
                        boxShadow: const [
                          BoxShadow(color: Color(0xAA000000), blurRadius: 22, spreadRadius: 2),
                        ],
                      ),
                    ),
                  ),
                  Image.asset(
                    CarView.asset,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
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

    // Dashed center line that scrolls down.
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = w * 0.008;
    final period = h / 5;
    for (var y = -period + phase * period; y < h; y += period) {
      canvas.drawLine(Offset(w * 0.5, y), Offset(w * 0.5, y + period * 0.45), dash);
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.phase != phase;
}
