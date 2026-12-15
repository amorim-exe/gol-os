import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../service/service_locator.dart';
import '../../service/vehicle_service.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/ticker.dart';

/// Odometer, oil change tracking and time on the road.
class CarScreen extends StatelessWidget {
  const CarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vehicle = ServiceLocator().vehicle;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Carro'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.tonalIcon(
              onPressed: () => Navigator.pushNamed(context, '/obd'),
              icon: const Icon(Icons.bluetooth),
              label: const Text('OBD-II'),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: vehicle,
        builder: (context, _) {
          final odo = vehicle.odometerKm;
          return Padding(
            padding: const EdgeInsets.fromLTRB(32, 8, 32, 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _Card(
                          title: 'Hodômetro',
                          value: odo == null ? '—' : formatKm(odo),
                          caption: 'Toque para atualizar',
                          icon: Icons.speed,
                          onTap: () async {
                            final km = await askNumber(context, title: 'Hodômetro', initial: odo);
                            if (km != null) await vehicle.setOdometer(km);
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: Ticker(
                          builder: (_) => _Card(
                            title: 'Tempo ligado',
                            value: formatDuration(vehicle.sessionDuration),
                            caption: 'Desde que o sistema iniciou',
                            icon: Icons.timer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(child: _OilCard(vehicle: vehicle)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OilCard extends StatelessWidget {
  final VehicleService vehicle;

  const _OilCard({required this.vehicle});

  @override
  Widget build(BuildContext context) {
    final status = vehicle.oilStatus;
    final left = vehicle.kmToOilChange;
    final (color, headline) = switch (status) {
      MaintenanceStatus.ok => (G5Theme.ok, 'Faltam ${formatKm(left!)}'),
      MaintenanceStatus.soon => (G5Theme.warn, 'Faltam ${formatKm(left!)}'),
      MaintenanceStatus.overdue => (G5Theme.danger, 'Atrasada ${formatKm(-left!)}'),
      MaintenanceStatus.unknown => (
        G5Theme.textMuted,
        vehicle.lastOilChangeKm == null ? 'Registre a última troca' : 'Informe o hodômetro',
      ),
    };
    final last = vehicle.lastOilChangeKm;
    final lastDate = vehicle.lastOilChangeDate;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: G5Theme.surface, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.oil_barrel, size: 32, color: color),
              const SizedBox(width: 12),
              const Text('Troca de óleo', style: TextStyle(fontSize: 22, color: G5Theme.textMuted)),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            headline,
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: color),
          ),
          const SizedBox(height: 12),
          if (last != null)
            Text(
              'Última: ${formatKm(last)}'
              '${lastDate == null ? '' : ' em ${lastDate.day}/${lastDate.month}/${lastDate.year}'}',
              style: const TextStyle(fontSize: 18),
            ),
          if (vehicle.nextOilChangeKm != null)
            Text(
              'Próxima: ${formatKm(vehicle.nextOilChangeKm!)}',
              style: const TextStyle(fontSize: 18),
            ),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () async {
              final km = await askNumber(
                context,
                title: 'Intervalo entre trocas',
                initial: vehicle.oilIntervalKm,
              );
              if (km != null && km > 0) await vehicle.setOilInterval(km);
            },
            child: Text(
              'A cada ${formatKm(vehicle.oilIntervalKm)} · alterar',
              style: const TextStyle(fontSize: 18),
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.check),
              label: const Text('Registrar troca'),
              onPressed: () async {
                final km = await askNumber(
                  context,
                  title: 'Troca feita com quantos km?',
                  initial: vehicle.odometerKm,
                );
                if (km != null) await vehicle.registerOilChange(km: km);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String title;
  final String value;
  final String caption;
  final IconData icon;
  final VoidCallback? onTap;

  const _Card({
    required this.title,
    required this.value,
    required this.caption,
    required this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: G5Theme.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Icon(icon, size: 28, color: G5Theme.accent),
                  const SizedBox(width: 12),
                  Text(title, style: const TextStyle(fontSize: 20, color: G5Theme.textMuted)),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Text(caption, style: const TextStyle(fontSize: 15, color: G5Theme.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}
