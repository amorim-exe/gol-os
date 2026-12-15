import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Rebuilds [builder] every [interval] (clocks, trip timers).
class Ticker extends StatefulWidget {
  final Duration interval;
  final WidgetBuilder builder;

  const Ticker({super.key, this.interval = const Duration(seconds: 1), required this.builder});

  @override
  State<Ticker> createState() => _TickerState();
}

class _TickerState extends State<Ticker> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.interval, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
