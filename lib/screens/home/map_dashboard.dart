import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../service/service_locator.dart';
import '../../service/weather_service.dart';
import '../../widgets/now_playing_source.dart';
import '../../widgets/panel.dart';
import '../../widgets/ticker.dart';
import '../music/now_playing_screen.dart';
import '../obd/obd_screen.dart';
import 'map_panel.dart';

/// Map-first home: a big map, date and weather, the music, and an icon bar.
class MapDashboard extends StatelessWidget {
  const MapDashboard({super.key});

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(_gap),
      child: Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 62, child: MapPanel(showSpeed: true)),
                SizedBox(width: _gap),
                Expanded(
                  flex: 38,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 118,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _DateCard()),
                            SizedBox(width: _gap),
                            Expanded(child: _WeatherCard()),
                          ],
                        ),
                      ),
                      SizedBox(height: _gap),
                      Expanded(child: _MediaCard()),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: _gap),
          _IconBar(),
        ],
      ),
    );
  }
}

class _CardLabel extends StatelessWidget {
  final String top;
  final String bottom;

  const _CardLabel(this.top, this.bottom);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        top.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11, letterSpacing: 1.2, color: G5Theme.textMuted),
      ),
      Text(
        bottom,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ],
  );
}

class _DateCard extends StatelessWidget {
  const _DateCard();

  @override
  Widget build(BuildContext context) {
    final settings = ServiceLocator().settings;
    return Panel(
      padding: const EdgeInsets.all(12),
      child: Ticker(
        builder: (context) {
          final now = DateTime.now();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _CardLabel(monthName(now), weekdayName(now))),
                  const Icon(Icons.calendar_month, size: 22, color: G5Theme.textMuted),
                ],
              ),
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '${now.day}',
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      height: 1,
                      color: G5Theme.accent,
                    ),
                  ),
                  const Spacer(),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatClock(now, use24h: settings.use24h),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

IconData weatherIcon(Weather w) => switch (w.code) {
  0 => w.isDay ? Icons.wb_sunny : Icons.nightlight_round,
  1 || 2 => Icons.cloud_queue,
  3 => Icons.cloud,
  45 || 48 => Icons.foggy,
  >= 51 && <= 67 || >= 80 && <= 82 => Icons.water_drop,
  >= 71 && <= 77 || 85 || 86 => Icons.ac_unit,
  >= 95 => Icons.thunderstorm,
  _ => Icons.cloud,
};

class _WeatherCard extends StatelessWidget {
  const _WeatherCard();

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return Panel(
      padding: const EdgeInsets.all(12),
      child: ListenableBuilder(
        listenable: Listenable.merge([sl.weather, sl.settings]),
        builder: (context, _) {
          final w = sl.weather.weather;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _CardLabel(
                      'Clima',
                      w?.description ?? (sl.weather.failed ? 'Sem internet' : 'Carregando…'),
                    ),
                  ),
                  Icon(
                    w == null ? Icons.cloud_off : weatherIcon(w),
                    size: 22,
                    color: w == null ? G5Theme.textMuted : G5Theme.warn,
                  ),
                ],
              ),
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    w == null ? '—' : '${w.temperatureC.round()}°',
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      height: 1,
                      color: G5Theme.accent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      sl.settings.city,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 13, color: G5Theme.textMuted),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Big media card: Gol's own player or the phone/other app's music.
class _MediaCard extends StatelessWidget {
  const _MediaCard();

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: ListenableBuilder(
        listenable: Listenable.merge([sl.player, sl.externalMedia]),
        builder: (context, _) {
          final player = sl.player;
          final other = sl.externalMedia.track;
          final own = player.current;
          if (own != null && showsOwnPlayer(player, sl.externalMedia)) {
            return _MediaBody(
              source: 'Biblioteca do Gol',
              sourceIcon: Icons.library_music,
              art: _artBox(Icons.music_note),
              title: own.title,
              artist: own.artist,
              playing: player.playing,
              progress: StreamBuilder<Duration>(
                stream: player.positionStream,
                builder: (context, snap) => _ProgressBar(
                  position: snap.data ?? player.position,
                  total: player.duration,
                  onSeek: player.seek,
                ),
              ),
              onPrevious: player.previous,
              onToggle: player.togglePlay,
              onNext: player.hasNext ? player.next : null,
            );
          }
          if (other != null) {
            return _MediaBody(
              source: other.appName,
              sourceIcon: other.isBluetooth ? Icons.bluetooth_audio : Icons.apps,
              art: ExternalArt(track: other, size: 300),
              title: other.title,
              artist: other.artist,
              playing: other.playing,
              progress: other.duration == null
                  ? const SizedBox(height: 24)
                  : Ticker(
                      builder: (_) => _ProgressBar(
                        position: other.positionAt(DateTime.now()),
                        total: other.duration,
                        onSeek: sl.externalMedia.seek,
                      ),
                    ),
              onPrevious: other.canSkipPrevious ? sl.externalMedia.previous : null,
              onToggle: sl.externalMedia.togglePlay,
              onNext: other.canSkipNext ? sl.externalMedia.next : null,
            );
          }
          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.pushNamed(context, '/music'),
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.music_note, size: 56, color: G5Theme.textMuted),
                  SizedBox(height: 8),
                  Text(
                    'Nenhuma música',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Toque para escolher',
                    style: TextStyle(fontSize: 14, color: G5Theme.textMuted),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static Widget _artBox(IconData icon) => Container(
    decoration: BoxDecoration(color: G5Theme.surfaceHigh, borderRadius: BorderRadius.circular(16)),
    child: Icon(icon, size: 64, color: G5Theme.accent),
  );
}

class _MediaBody extends StatelessWidget {
  final String source;
  final IconData sourceIcon;
  final Widget art;
  final String title;
  final String artist;
  final bool playing;
  final Widget progress;
  final VoidCallback? onPrevious;
  final VoidCallback onToggle;
  final VoidCallback? onNext;

  const _MediaBody({
    required this.source,
    required this.sourceIcon,
    required this.art,
    required this.title,
    required this.artist,
    required this.playing,
    required this.progress,
    required this.onPrevious,
    required this.onToggle,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(sourceIcon, size: 18, color: G5Theme.ok),
            const SizedBox(width: 8),
            Expanded(child: _CardLabel('Tocando de', source)),
            IconButton(
              tooltip: 'Tela cheia',
              style: IconButton.styleFrom(minimumSize: const Size(40, 40)),
              icon: const Icon(Icons.open_in_full, size: 20),
              onPressed: () => Navigator.pushNamed(context, '/now-playing'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(borderRadius: BorderRadius.circular(16), child: art),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        Text(
          artist.isEmpty ? ' ' : artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: G5Theme.textMuted),
        ),
        progress,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              tooltip: 'Anterior',
              icon: const Icon(Icons.skip_previous_rounded, size: 34),
              onPressed: onPrevious,
            ),
            IconButton.filled(
              tooltip: playing ? 'Pausar' : 'Tocar',
              style: IconButton.styleFrom(
                minimumSize: const Size(56, 56),
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                foregroundColor: Colors.white,
              ),
              icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 32),
              onPressed: onToggle,
            ),
            IconButton(
              tooltip: 'Próxima',
              icon: const Icon(Icons.skip_next_rounded, size: 34),
              onPressed: onNext,
            ),
          ],
        ),
      ],
    );
  }
}

/// Song progress you can drag to move forward or back. While dragging, the
/// thumb follows the finger and the song jumps when it is released.
class _ProgressBar extends StatefulWidget {
  final Duration position;
  final Duration? total;
  final Future<void> Function(Duration to) onSeek;

  const _ProgressBar({required this.position, required this.total, required this.onSeek});

  @override
  State<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends State<_ProgressBar> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final totalMs = (widget.total ?? Duration.zero).inMilliseconds.toDouble();
    final canSeek = totalMs > 0;
    final value = _dragging ?? widget.position.inMilliseconds.toDouble().clamp(0.0, totalMs);
    const style = TextStyle(fontSize: 12, color: G5Theme.textMuted);
    return Row(
      children: [
        SizedBox(
          width: 40,
          child: Text(formatDuration(Duration(milliseconds: value.round())), style: style),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              activeTrackColor: G5Theme.accent,
              inactiveTrackColor: Colors.white.withValues(alpha: 0.1),
              thumbColor: Colors.white,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
              padding: EdgeInsets.zero,
            ),
            child: Slider(
              value: canSeek ? value : 0,
              max: canSeek ? totalMs : 1,
              onChanged: canSeek ? (v) => setState(() => _dragging = v) : null,
              onChangeEnd: canSeek
                  ? (v) async {
                      await widget.onSeek(Duration(milliseconds: v.round()));
                      if (mounted) setState(() => _dragging = null);
                    }
                  : null,
            ),
          ),
        ),
        SizedBox(
          width: 40,
          child: Text(
            formatDuration(widget.total ?? Duration.zero),
            textAlign: TextAlign.right,
            style: style,
          ),
        ),
      ],
    );
  }
}

/// Icon-only navigation bar.
class _IconBar extends StatelessWidget {
  const _IconBar();

  @override
  Widget build(BuildContext context) {
    final obd = ServiceLocator().obd;
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: G5Theme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          const _BarIcon(icon: Icons.home_rounded, tooltip: 'Início', selected: true),
          const _BarIcon(icon: Icons.music_note_rounded, tooltip: 'Música', route: '/music'),
          const _BarIcon(icon: Icons.navigation_rounded, tooltip: 'Mapas', route: '/maps'),
          const _BarIcon(icon: Icons.directions_car_rounded, tooltip: 'Carro', route: '/car'),
          ListenableBuilder(
            listenable: obd,
            builder: (context, _) => _BarIcon(
              icon: Icons.bluetooth_rounded,
              tooltip: 'OBD-II',
              route: '/obd',
              dot: obdIndicator(obd.state).$1,
            ),
          ),
          const _BarIcon(icon: Icons.settings_rounded, tooltip: 'Config', route: '/settings'),
        ],
      ),
    );
  }
}

class _BarIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final String? route;
  final bool selected;
  final Color? dot;

  const _BarIcon({
    required this.icon,
    required this.tooltip,
    this.route,
    this.selected = false,
    this.dot,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: tooltip,
          style: IconButton.styleFrom(
            minimumSize: const Size(52, 52),
            backgroundColor: selected ? Colors.white.withValues(alpha: 0.1) : null,
          ),
          icon: Icon(icon, size: 30, color: selected ? G5Theme.accent : Colors.white),
          onPressed: route == null ? null : () => Navigator.pushNamed(context, route!),
        ),
        if (dot != null)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
          ),
      ],
    );
  }
}
