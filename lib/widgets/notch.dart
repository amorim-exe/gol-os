import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/route_tracker.dart';
import '../core/theme.dart';
import '../screens/home/map_dashboard.dart' show weatherIcon;
import '../screens/music/now_playing_screen.dart' show ExternalArt;
import '../screens/obd/obd_screen.dart' show obdIndicator;
import '../service/service_locator.dart';
import '../service/system_service.dart';
import 'now_playing_source.dart';
import 'seek_bar.dart';
import 'ticker.dart';

/// A pill at the top of every screen but the home: clock, music and
/// weather. Tap or pull it down for music, quick controls and apps.
class Notch extends StatefulWidget {
  final Widget child;

  const Notch({super.key, required this.child});

  @override
  State<Notch> createState() => _NotchState();
}

class _NotchState extends State<Notch> {
  bool _open = false;
  Timer? _autoClose;

  static const closeAfter = Duration(seconds: 10);

  void _setOpen(bool open) {
    if (open == _open) return;
    setState(() => _open = open);
    if (open) {
      ServiceLocator().system.refresh();
      _touch();
    } else {
      _autoClose?.cancel();
    }
  }

  /// Any touch inside the panel keeps it open a while longer.
  void _touch() {
    _autoClose?.cancel();
    _autoClose = Timer(closeAfter, () {
      if (mounted) _setOpen(false);
    });
  }

  @override
  void dispose() {
    _autoClose?.cancel();
    super.dispose();
  }

  void _go(String route) {
    _setOpen(false);
    final nav = appNavigatorKey.currentState;
    if (nav == null) return;
    if (route == '/') {
      nav.popUntil((r) => r.isFirst);
    } else if (routeTracker.current.value != route) {
      nav.pushNamed(route);
    }
  }

  // The notch sits above the app's navigator, so it brings its own overlay
  // (for tooltips) and material (for ink).
  late final _entry = OverlayEntry(builder: _buildNotch);

  @override
  void didUpdateWidget(Notch oldWidget) {
    super.didUpdateWidget(oldWidget);
    _entry.markNeedsBuild();
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _entry.markNeedsBuild();
  }

  @override
  Widget build(BuildContext context) => Overlay(initialEntries: [_entry]);

  Widget _buildNotch(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: routeTracker.current,
      builder: (context, route, _) {
        final visible = route != null && route != '/';
        if (!visible && _open) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _setOpen(false));
        }
        return Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              widget.child,
              if (visible && _open)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _setOpen(false),
                    child: const ColoredBox(color: Color(0x99000000)),
                  ),
                ),
              if (visible)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Center(
                      child: GestureDetector(
                        onVerticalDragEnd: (d) {
                          final v = d.primaryVelocity ?? 0;
                          if (v > 100) _setOpen(true);
                          if (v < -100) _setOpen(false);
                        },
                        child: Listener(
                          onPointerDown: (_) => _open ? _touch() : null,
                          child: AnimatedSize(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: _open
                                ? _Panel(onGo: _go, onClose: () => _setOpen(false))
                                : _Pill(onTap: () => _setOpen(true)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

const _notchColor = Color(0xFF050608);

class _Pill extends StatelessWidget {
  final VoidCallback onTap;

  const _Pill({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return Material(
      color: _notchColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
      ),
      child: InkWell(
        key: const ValueKey('notch-pill'),
        onTap: onTap,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
        child: Container(
          height: 34,
          constraints: const BoxConstraints(minWidth: 200, maxWidth: 380),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ListenableBuilder(
            listenable: Listenable.merge([sl.player, sl.externalMedia, sl.weather, sl.settings]),
            builder: (context, _) {
              final w = sl.weather.weather;
              final title = _nowPlayingTitle();
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Ticker(
                    builder: (_) => Text(
                      formatClock(DateTime.now(), use24h: sl.settings.use24h),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (title != null) ...[
                    const SizedBox(width: 12),
                    const Icon(Icons.graphic_eq, size: 16, color: G5Theme.ok),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: G5Theme.textMuted),
                      ),
                    ),
                  ],
                  if (w != null) ...[
                    const SizedBox(width: 12),
                    Icon(weatherIcon(w), size: 16, color: G5Theme.warn),
                    const SizedBox(width: 4),
                    Text(
                      '${w.temperatureC.round()}°',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ],
                  const SizedBox(width: 8),
                  const Icon(Icons.expand_more, size: 18, color: G5Theme.textMuted),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Title of what is playing right now, if anything.
  static String? _nowPlayingTitle() {
    final sl = ServiceLocator();
    final own = sl.player.current;
    if (own != null && showsOwnPlayer(sl.player, sl.externalMedia)) {
      return sl.player.playing ? own.title : null;
    }
    final other = sl.externalMedia.track;
    return (other != null && other.playing) ? other.title : null;
  }
}

class _Panel extends StatelessWidget {
  final void Function(String route) onGo;
  final VoidCallback onClose;

  const _Panel({required this.onGo, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Container(
      key: const ValueKey('notch-panel'),
      width: (width - 32).clamp(0, 960),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      decoration: const BoxDecoration(
        color: _notchColor,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [BoxShadow(color: Color(0xAA000000), blurRadius: 24)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Header(onGo: onGo),
          const SizedBox(height: 10),
          SizedBox(
            height: 196,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Expanded(flex: 34, child: _MusicTile()),
                const SizedBox(width: 10),
                const Expanded(flex: 16, child: _WeatherTile()),
                const SizedBox(width: 10),
                const Expanded(flex: 20, child: _ControlsTile()),
                const SizedBox(width: 10),
                Expanded(flex: 26, child: _AppsTile(onGo: onGo)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Fechar',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.expand_less, color: G5Theme.textMuted),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final void Function(String route) onGo;

  const _Header({required this.onGo});

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return Row(
      children: [
        const Text('Gol', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(width: 10),
        _Chip(child: Ticker(builder: (_) => Text(formatShortDate(DateTime.now())))),
        const Spacer(),
        ListenableBuilder(
          listenable: sl.obd,
          builder: (context, _) {
            final (color, label) = obdIndicator(sl.obd.state);
            return _Chip(
              onTap: () => onGo('/obd'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, size: 9, color: color),
                  const SizedBox(width: 6),
                  Text(label),
                ],
              ),
            );
          },
        ),
        const SizedBox(width: 8),
        Ticker(
          builder: (_) => Text(
            formatClock(DateTime.now(), use24h: sl.settings.use24h),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _Chip({required this.child, this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF16181C),
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: DefaultTextStyle.merge(
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          child: child,
        ),
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const _Tile({required this.child, this.padding = const EdgeInsets.all(12)});

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: const Color(0xFF111316),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
    ),
    child: child,
  );
}

class _MusicTile extends StatelessWidget {
  const _MusicTile();

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return _Tile(
      child: ListenableBuilder(
        listenable: Listenable.merge([sl.player, sl.externalMedia]),
        builder: (context, _) {
          final player = sl.player;
          final own = player.current;
          final other = sl.externalMedia.track;
          final ownWins = own != null && showsOwnPlayer(player, sl.externalMedia);

          if (!ownWins && other == null) {
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => appNavigatorKey.currentState?.pushNamed('/music'),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.music_note, size: 40, color: G5Theme.textMuted),
                    SizedBox(height: 6),
                    Text('Nenhuma música', style: TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            );
          }

          final Widget art = ownWins
              ? Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: G5Theme.surfaceHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.music_note, size: 36, color: G5Theme.accent),
                )
              : ExternalArt(track: other!, size: 72);
          final title = ownWins ? own.title : other!.title;
          final artist = ownWins ? own.artist : other!.artist;
          final playing = ownWins ? player.playing : other!.playing;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  art,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        if (artist.isNotEmpty)
                          Text(
                            artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, color: G5Theme.textMuted),
                          ),
                        Text(
                          ownWins ? 'Biblioteca do Gol' : other!.appName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: G5Theme.accent),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              if (ownWins)
                StreamBuilder<Duration>(
                  stream: player.positionStream,
                  builder: (context, snap) => SeekBar(
                    position: snap.data ?? player.position,
                    total: player.duration,
                    onSeek: player.seek,
                  ),
                )
              else if (other!.duration != null)
                Ticker(
                  builder: (_) => SeekBar(
                    position: other.positionAt(DateTime.now()),
                    total: other.duration,
                    onSeek: sl.externalMedia.seek,
                  ),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    tooltip: 'Anterior',
                    icon: const Icon(Icons.skip_previous_rounded, size: 30),
                    onPressed: ownWins
                        ? player.previous
                        : (other!.canSkipPrevious ? sl.externalMedia.previous : null),
                  ),
                  IconButton.filled(
                    tooltip: playing ? 'Pausar' : 'Tocar',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                    ),
                    icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    onPressed: ownWins ? player.togglePlay : sl.externalMedia.togglePlay,
                  ),
                  IconButton(
                    tooltip: 'Próxima',
                    icon: const Icon(Icons.skip_next_rounded, size: 30),
                    onPressed: ownWins
                        ? (player.hasNext ? player.next : null)
                        : (other!.canSkipNext ? sl.externalMedia.next : null),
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

class _WeatherTile extends StatelessWidget {
  const _WeatherTile();

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return _Tile(
      child: ListenableBuilder(
        listenable: Listenable.merge([sl.weather, sl.settings]),
        builder: (context, _) {
          final w = sl.weather.weather;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                w == null ? Icons.cloud_off : weatherIcon(w),
                size: 34,
                color: w == null ? G5Theme.textMuted : G5Theme.warn,
              ),
              const Spacer(),
              FittedBox(
                child: Text(
                  w == null ? '—' : '${w.temperatureC.round()}°',
                  style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, height: 1),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                sl.settings.city,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              Text(
                w?.description ?? (sl.weather.failed ? 'Sem internet' : 'Carregando…'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: G5Theme.textMuted),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ControlsTile extends StatelessWidget {
  const _ControlsTile();

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return _Tile(
      padding: const EdgeInsets.all(8),
      child: ListenableBuilder(
        listenable: Listenable.merge([sl.system, sl.settings]),
        builder: (context, _) {
          final sys = sl.system;
          final on = sys.supported;
          final vol = sys.volume;
          final bright = sys.brightness;
          return Column(
            children: [
              Expanded(
                child: _ControlRow(
                  icon: Icons.volume_up_rounded,
                  label: vol == null ? 'Volume' : '${vol.$1}/${vol.$2}',
                  onDown: on ? () => sys.changeVolume(up: false) : null,
                  onUp: on ? () => sys.changeVolume(up: true) : null,
                  downTooltip: 'Abaixar volume',
                  upTooltip: 'Aumentar volume',
                ),
              ),
              Expanded(
                child: _ControlRow(
                  icon: Icons.light_mode_rounded,
                  label: bright == null ? 'Brilho' : '${(bright * 100).round()}%',
                  onDown: on ? () => sys.changeBrightness(up: false) : null,
                  onUp: on ? () => sys.changeBrightness(up: true) : null,
                  downTooltip: 'Menos brilho',
                  upTooltip: 'Mais brilho',
                ),
              ),
              Expanded(
                child: _Toggle(
                  icon: Icons.screen_lock_portrait_rounded,
                  label: 'Tela ligada',
                  value: sl.settings.keepScreenOn,
                  onChanged: sl.settings.setKeepScreenOn,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ControlRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onDown;
  final VoidCallback? onUp;
  final String downTooltip;
  final String upTooltip;

  const _ControlRow({
    required this.icon,
    required this.label,
    required this.onDown,
    required this.onUp,
    required this.downTooltip,
    required this.upTooltip,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: downTooltip,
        visualDensity: VisualDensity.compact,
        icon: const Icon(Icons.remove_rounded),
        onPressed: onDown,
      ),
      Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: onDown == null ? G5Theme.textMuted : Colors.white),
            FittedBox(
              child: Text(label, style: const TextStyle(fontSize: 11, color: G5Theme.textMuted)),
            ),
          ],
        ),
      ),
      IconButton(
        tooltip: upTooltip,
        visualDensity: VisualDensity.compact,
        icon: const Icon(Icons.add_rounded),
        onPressed: onUp,
      ),
    ],
  );
}

class _Toggle extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _Toggle({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: () => onChanged(!value),
    child: Row(
      children: [
        const SizedBox(width: 10),
        Icon(icon, size: 18, color: value ? G5Theme.accent : G5Theme.textMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12),
          ),
        ),
        Transform.scale(
          scale: 0.7,
          child: Switch(value: value, onChanged: onChanged),
        ),
      ],
    ),
  );
}

class _AppsTile extends StatelessWidget {
  final void Function(String route) onGo;

  const _AppsTile({required this.onGo});

  @override
  Widget build(BuildContext context) {
    final system = ServiceLocator().system;
    return _Tile(
      padding: const EdgeInsets.all(8),
      child: ListenableBuilder(
        listenable: system,
        builder: (context, _) {
          final items = <Widget>[
            _AppButton(
              name: 'Início',
              icon: Icons.home_rounded,
              color: G5Theme.accent,
              onTap: () => onGo('/'),
            ),
            _AppButton(
              name: 'Música',
              icon: Icons.music_note_rounded,
              color: const Color(0xFFE8A13A),
              onTap: () => onGo('/music'),
            ),
            _AppButton(
              name: 'Carro',
              icon: Icons.directions_car_rounded,
              color: const Color(0xFF8E8E93),
              onTap: () => onGo('/car'),
            ),
            for (final app in system.apps.take(3)) _QuickAppButton(app: app, onGo: onGo),
            if (system.apps.length < 3)
              _AppButton(
                name: 'Config',
                icon: Icons.settings_rounded,
                color: const Color(0xFF8E5BD6),
                onTap: () => onGo('/settings'),
              ),
          ];
          return GridView.count(
            crossAxisCount: 3,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.05,
            children: items.take(6).toList(),
          );
        },
      ),
    );
  }
}

class _QuickAppButton extends StatelessWidget {
  final QuickApp app;
  final void Function(String route) onGo;

  const _QuickAppButton({required this.app, required this.onGo});

  @override
  Widget build(BuildContext context) => _AppButton(
    name: app.name,
    icon: app.icon,
    color: app.color,
    onTap: () async {
      final ok = await ServiceLocator().system.launch(app);
      if (ok) onGo(routeTracker.current.value ?? '/');
    },
  );
}

class _AppButton extends StatelessWidget {
  final String name;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _AppButton({
    required this.name,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: onTap,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(11)),
          child: Icon(icon, size: 22, color: Colors.white),
        ),
        const SizedBox(height: 4),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: G5Theme.textMuted),
        ),
      ],
    ),
  );
}
