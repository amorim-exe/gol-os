import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../service/service_locator.dart';
import '../../service/vehicle_service.dart';
import '../../widgets/big_tile.dart';
import '../../widgets/mini_player.dart';
import '../../widgets/ticker.dart';

/// The dashboard: clock, date, now playing and the four main shortcuts.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
          child: ListenableBuilder(
            listenable: Listenable.merge([sl.settings, sl.vehicle]),
            builder: (context, _) {
              final oil = sl.vehicle.oilStatus;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Ticker(
                    builder: (context) {
                      final now = DateTime.now();
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Flexible(
                            flex: 3,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                formatClock(now, use24h: sl.settings.use24h),
                                style: const TextStyle(
                                  fontSize: 84,
                                  fontWeight: FontWeight.w700,
                                  height: 1,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 24),
                          Flexible(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  sl.settings.city,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatLongDate(now),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 20, color: G5Theme.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  if (oil == MaintenanceStatus.soon || oil == MaintenanceStatus.overdue)
                    _OilBanner(status: oil, kmLeft: sl.vehicle.kmToOilChange!),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'G5 OS',
                        style: TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.w800,
                          color: Colors.white12,
                        ),
                      ),
                    ),
                  ),
                  const MiniPlayer(compact: true),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 132,
                    child: Row(
                      children: [
                        for (final (i, tile) in [
                          (Icons.music_note, 'Música', '/music', null),
                          (Icons.map, 'Mapas', '/maps', null),
                          (
                            Icons.directions_car,
                            'Carro',
                            '/car',
                            switch (oil) {
                              MaintenanceStatus.overdue => G5Theme.danger,
                              MaintenanceStatus.soon => G5Theme.warn,
                              _ => null,
                            },
                          ),
                          (Icons.settings, 'Config', '/settings', null),
                        ].indexed) ...[
                          if (i > 0) const SizedBox(width: 16),
                          Expanded(
                            child: BigTile(
                              icon: tile.$1,
                              label: tile.$2,
                              badgeColor: tile.$4,
                              onTap: () => Navigator.pushNamed(context, tile.$3),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _OilBanner extends StatelessWidget {
  final MaintenanceStatus status;
  final int kmLeft;

  const _OilBanner({required this.status, required this.kmLeft});

  @override
  Widget build(BuildContext context) {
    final overdue = status == MaintenanceStatus.overdue;
    final color = overdue ? G5Theme.danger : G5Theme.warn;
    return Material(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.pushNamed(context, '/car'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.oil_barrel, color: color),
              const SizedBox(width: 12),
              Text(
                overdue
                    ? 'Troca de óleo atrasada em ${formatKm(-kmLeft)}'
                    : 'Troca de óleo em ${formatKm(kmLeft)}',
                style: TextStyle(fontSize: 18, color: color, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
