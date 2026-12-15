import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../service/service_locator.dart';
import '../../service/trip_service.dart';
import '../../widgets/arc_gauge.dart';
import '../../widgets/panel.dart';
import '../../widgets/ticker.dart';

/// Speed (GPS) and RPM (OBD-II) dials.
class GaugesPanel extends StatelessWidget {
  const GaugesPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return Panel(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
      child: ListenableBuilder(
        listenable: Listenable.merge([sl.trip, sl.obd]),
        builder: (context, _) {
          final hasGps = sl.trip.status == GpsStatus.active;
          // The car's own speed sensor wins over the GPS when OBD is connected.
          final speed = sl.obd.data.speedKmh ?? (hasGps ? sl.trip.speedKmh : null);
          return Row(
            children: [
              Expanded(
                child: Center(
                  child: ArcGauge(value: speed, max: 180, unit: 'km/h'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Center(
                  child: ArcGauge(
                    value: sl.obd.data.rpm,
                    max: 7000,
                    unit: 'rpm',
                    colors: const [G5Theme.warn, G5Theme.danger],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Distance, time and speeds of the current trip.
class TripPanel extends StatelessWidget {
  const TripPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final trip = ServiceLocator().trip;
    return Panel(
      padding: const EdgeInsets.all(10),
      child: ListenableBuilder(
        listenable: trip,
        builder: (context, _) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 11,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFE8ECF1), Color(0xFF9AA3AE)],
                  ),
                ),
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: Color(0xFF111418)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const Text(
                        'Viagem',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      FittedBox(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              formatDecimal(trip.distanceKm),
                              style: const TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w800,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              'km',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      Ticker(
                        interval: const Duration(seconds: 30),
                        builder: (_) => Text(
                          formatHm(trip.elapsed),
                          style: const TextStyle(fontSize: 14, color: Color(0xFF3A414A)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 9,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Stat(value: trip.averageKmh.round().toString(), label: 'Média km/h'),
                  _Stat(value: trip.maxKmh.round().toString(), label: 'Máx km/h'),
                  _Stat(value: formatHm(trip.movingTime), label: 'Rodando'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;

  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      FittedBox(
        child: Text(
          value,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, height: 1.1),
        ),
      ),
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, color: G5Theme.textMuted),
      ),
    ],
  );
}
