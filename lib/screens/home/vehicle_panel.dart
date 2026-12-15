import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../service/service_locator.dart';
import '../../service/trip_service.dart';
import '../../service/vehicle_service.dart';
import '../../widgets/car_view.dart';
import '../../widgets/panel.dart';
import '../../widgets/ticker.dart';

(Color, String) gpsIndicator(GpsStatus s) => switch (s) {
  GpsStatus.active => (G5Theme.ok, 'GPS ativo'),
  GpsStatus.starting || GpsStatus.searching => (G5Theme.warn, 'Procurando GPS'),
  GpsStatus.denied => (G5Theme.danger, 'GPS sem permissão'),
  GpsStatus.off => (G5Theme.danger, 'GPS desligado'),
  GpsStatus.unavailable => (G5Theme.textMuted, 'Sem GPS'),
};

/// Center of the dashboard: clock, the car, engine readings and oil life.
class VehiclePanel extends StatelessWidget {
  const VehiclePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: ListenableBuilder(
        listenable: Listenable.merge([sl.trip, sl.vehicle, sl.settings, sl.obd]),
        builder: (context, _) {
          final (gpsColor, gpsLabel) = gpsIndicator(sl.trip.status);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Flexible(
                    child: StatusPill(color: gpsColor, label: gpsLabel),
                  ),
                  if (sl.obd.data.checkEngine == true) ...[
                    const SizedBox(width: 8),
                    const Flexible(
                      child: StatusPill(color: G5Theme.danger, label: 'Injeção'),
                    ),
                  ],
                  const SizedBox(width: 10),
                  const Expanded(child: _Clock()),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pushNamed(context, '/car'),
                  child: CarView(moving: sl.trip.speedKmh >= TripService.movingKmh),
                ),
              ),
              const SizedBox(height: 12),
              _Readings(vehicle: sl.vehicle),
              const SizedBox(height: 12),
              _OilLife(vehicle: sl.vehicle),
            ],
          );
        },
      ),
    );
  }
}

class _Clock extends StatelessWidget {
  const _Clock();

  @override
  Widget build(BuildContext context) {
    final settings = ServiceLocator().settings;
    return Ticker(
      builder: (context) {
        final now = DateTime.now();
        final use24h = settings.use24h;
        final hour = use24h ? now.hour : (now.hour % 12 == 0 ? 12 : now.hour % 12);
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Flexible(
              child: Text(
                '${settings.city} · ${formatShortDate(now)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 14, color: G5Theme.textMuted),
              ),
            ),
            const SizedBox(width: 12),
            // The clock shrinks instead of overflowing on narrow screens.
            Flexible(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Digits(twoDigits(hour)),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 3),
                      child: Text(':', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    ),
                    _Digits(twoDigits(now.minute)),
                    if (!use24h) ...[
                      const SizedBox(width: 6),
                      Text(
                        now.hour < 12 ? 'AM' : 'PM',
                        style: const TextStyle(fontSize: 13, color: G5Theme.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Digits extends StatelessWidget {
  final String text;

  const _Digits(this.text);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: G5Theme.surfaceHigh, borderRadius: BorderRadius.circular(10)),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    ),
  );
}

class _Readings extends StatelessWidget {
  final VehicleService vehicle;

  const _Readings({required this.vehicle});

  @override
  Widget build(BuildContext context) {
    final left = vehicle.kmToOilChange;
    final oilColor = switch (vehicle.oilStatus) {
      MaintenanceStatus.ok => G5Theme.ok,
      MaintenanceStatus.soon => G5Theme.warn,
      MaintenanceStatus.overdue => G5Theme.danger,
      MaintenanceStatus.unknown => G5Theme.textMuted,
    };
    final obd = ServiceLocator().obd.data;
    final battery = obd.batteryV;
    final coolant = obd.coolantC;
    return Row(
      children: [
        Expanded(
          child: _Reading(
            label: 'Bateria',
            value: battery == null ? '—' : formatDecimal(battery),
            unit: 'V',
            // Below ~12 V with the engine running the alternator may be failing.
            color: battery != null && battery < 11.8 ? G5Theme.warn : null,
          ),
        ),
        Expanded(
          child: _Reading(
            label: 'Motor',
            value: coolant == null ? '—' : coolant.round().toString(),
            unit: '°C',
            color: coolant != null && coolant >= 105 ? G5Theme.danger : null,
          ),
        ),
        Expanded(
          child: _Reading(
            label: 'Troca de óleo',
            value: left == null ? '—' : formatKm(left).replaceAll(' km', ''),
            unit: 'km',
            color: oilColor,
          ),
        ),
      ],
    );
  }
}

class _Reading extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color? color;

  const _Reading({required this.label, required this.value, required this.unit, this.color});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        label.toUpperCase(),
        maxLines: 1,
        style: const TextStyle(fontSize: 11, letterSpacing: 1.2, color: G5Theme.textMuted),
      ),
      const SizedBox(height: 4),
      FittedBox(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w600,
                color: color ?? (value == '—' ? G5Theme.textMuted : Colors.white),
              ),
            ),
            const SizedBox(width: 3),
            Text(unit, style: const TextStyle(fontSize: 13, color: G5Theme.textMuted)),
          ],
        ),
      ),
    ],
  );
}

class _OilLife extends StatelessWidget {
  final VehicleService vehicle;

  const _OilLife({required this.vehicle});

  @override
  Widget build(BuildContext context) {
    final used = vehicle.oilLifeUsed;
    final status = vehicle.oilStatus;
    final color = switch (status) {
      MaintenanceStatus.overdue => G5Theme.danger,
      MaintenanceStatus.soon => G5Theme.warn,
      _ => G5Theme.ok,
    };
    final caption = switch (status) {
      MaintenanceStatus.overdue => 'Troca atrasada',
      MaintenanceStatus.soon => 'Troca em breve',
      MaintenanceStatus.ok => 'Próxima troca em ${formatKm(vehicle.nextOilChangeKm!)}',
      MaintenanceStatus.unknown => 'Registre a troca de óleo na tela Carro',
    };
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => Navigator.pushNamed(context, '/car'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.oil_barrel, size: 18, color: used == null ? G5Theme.textMuted : color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              if (used != null)
                Text(
                  '${(100 - used * 100).clamp(0, 100).round()}%',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: used == null ? 0 : (1 - used).clamp(0.0, 1.0),
              color: color,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
            ),
          ),
        ],
      ),
    );
  }
}
