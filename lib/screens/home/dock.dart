import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../service/service_locator.dart';
import '../../service/trip_service.dart';
import '../../widgets/panel.dart';
import '../../media/external_media.dart';
import '../../widgets/now_playing_source.dart';
import '../music/now_playing_screen.dart';
import '../obd/obd_screen.dart';
import 'vehicle_panel.dart';

/// Bottom bar: media controls, app shortcuts and connection status.
class Dock extends StatelessWidget {
  const Dock({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 84,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: G5Theme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
      ),
      child: Row(
        children: [
          // Both sides get the same width so the shortcuts sit in the exact center.
          const Expanded(child: _MediaControls()),
          const SizedBox(width: 8),
          for (final (icon, label, route) in const [
            (Icons.music_note, 'Música', '/music'),
            (Icons.map, 'Mapas', '/maps'),
            (Icons.directions_car, 'Carro', '/car'),
            (Icons.settings, 'Config', '/settings'),
          ])
            _DockButton(icon: icon, label: label, route: route),
          const SizedBox(width: 8),
          const Expanded(child: _Status()),
        ],
      ),
    );
  }
}

class _MediaControls extends StatelessWidget {
  const _MediaControls();

  @override
  Widget build(BuildContext context) {
    final player = ServiceLocator().player;
    final external = ServiceLocator().externalMedia;
    return ListenableBuilder(
      listenable: Listenable.merge([player, external]),
      builder: (context, _) {
        final other = external.track;
        if (other != null && !showsOwnPlayer(player, external)) {
          return _ExternalControls(track: other);
        }
        final track = player.current;
        if (track == null) {
          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.pushNamed(context, '/music'),
            child: const Row(
              children: [
                SizedBox(width: 8),
                Icon(Icons.play_circle_outline, size: 40, color: G5Theme.textMuted),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nenhuma música',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Toque para escolher',
                        style: TextStyle(fontSize: 13, color: G5Theme.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        return Row(
          children: [
            IconButton(
              tooltip: 'Anterior',
              icon: const Icon(Icons.fast_rewind_rounded, size: 34),
              onPressed: player.previous,
            ),
            IconButton(
              tooltip: player.playing ? 'Pausar' : 'Tocar',
              icon: Icon(player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 40),
              onPressed: player.togglePlay,
            ),
            IconButton(
              tooltip: 'Próxima',
              icon: const Icon(Icons.fast_forward_rounded, size: 34),
              onPressed: player.hasNext ? player.next : null,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => Navigator.pushNamed(context, '/now-playing'),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    if (track.artist.isNotEmpty)
                      Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: G5Theme.textMuted),
                      ),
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

class _DockButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String route;

  const _DockButton({required this.icon, required this.label, required this.route});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.pushNamed(context, route),
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF3A3F47), Color(0xFF24282E)],
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Icon(icon, size: 24),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, color: G5Theme.textMuted)),
          ],
        ),
      ),
    ),
  );
}

class _Status extends StatelessWidget {
  const _Status();

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return ListenableBuilder(
      listenable: Listenable.merge([sl.trip, sl.obd]),
      builder: (context, _) {
        final gps = gpsIndicator(sl.trip.status);
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Flexible(
              child: InkWell(
                borderRadius: BorderRadius.circular(30),
                onTap: () => Navigator.pushNamed(context, '/obd'),
                child: StatusPill(color: obdIndicator(sl.obd.state).$1, label: 'OBD'),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: StatusPill(
                color: gps.$1,
                label: sl.trip.status == GpsStatus.active ? 'GPS' : 'GPS —',
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Controls for music another app plays (the phone over Bluetooth...).
class _ExternalControls extends StatelessWidget {
  final ExternalTrack track;

  const _ExternalControls({required this.track});

  @override
  Widget build(BuildContext context) {
    final media = ServiceLocator().externalMedia;
    final subtitle = [track.artist, track.appName].where((s) => s.isNotEmpty).join(' · ');
    return Row(
      children: [
        IconButton(
          tooltip: 'Anterior',
          icon: const Icon(Icons.fast_rewind_rounded, size: 34),
          onPressed: track.canSkipPrevious ? media.previous : null,
        ),
        IconButton(
          tooltip: track.playing ? 'Pausar' : 'Tocar',
          icon: Icon(track.playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 40),
          onPressed: media.togglePlay,
        ),
        IconButton(
          tooltip: 'Próxima',
          icon: const Icon(Icons.fast_forward_rounded, size: 34),
          onPressed: track.canSkipNext ? media.next : null,
        ),
        const SizedBox(width: 6),
        ExternalArt(track: track, size: 48),
        const SizedBox(width: 10),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.pushNamed(context, '/now-playing'),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: G5Theme.textMuted),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
