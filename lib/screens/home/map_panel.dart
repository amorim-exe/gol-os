import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../service/service_locator.dart';
import '../../service/trip_service.dart';
import '../../widgets/panel.dart';
import '../maps/maps_screen.dart';

/// Live dark map centered on the car, with a shortcut to start navigation.
class MapPanel extends StatefulWidget {
  /// Show the current speed in a bubble over the map (map-first layout).
  final bool showSpeed;

  const MapPanel({super.key, this.showSpeed = false});

  @override
  State<MapPanel> createState() => _MapPanelState();
}

class _MapPanelState extends State<MapPanel> {
  static const _fallback = LatLng(-23.5505, -46.6333); // São Paulo
  static const _zoom = 16.0;

  final _sl = ServiceLocator();
  final _map = MapController();
  bool _ready = false;
  bool _follow = true;

  @override
  void initState() {
    super.initState();
    _sl.trip.addListener(_onTrip);
  }

  @override
  void dispose() {
    _sl.trip.removeListener(_onTrip);
    super.dispose();
  }

  LatLng? get _carPosition {
    final p = _sl.trip.position;
    return p == null ? null : LatLng(p.latitude, p.longitude);
  }

  void _onTrip() {
    final pos = _carPosition;
    if (_ready && _follow && pos != null) _map.move(pos, _map.camera.zoom);
    setState(() {});
  }

  void _recenter() {
    setState(() => _follow = true);
    final pos = _carPosition;
    if (_ready && pos != null) _map.move(pos, _zoom);
  }

  @override
  Widget build(BuildContext context) {
    final pos = _carPosition;
    return Panel(
      padding: EdgeInsets.zero,
      color: const Color(0xFF111316),
      child: Stack(
        children: [
          Positioned.fill(
            child: _sl.liveMap
                ? FlutterMap(
                    mapController: _map,
                    options: MapOptions(
                      initialCenter: pos ?? _fallback,
                      initialZoom: _zoom,
                      backgroundColor: const Color(0xFF111316),
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                      onMapReady: () => _ready = true,
                      onPositionChanged: (_, hasGesture) {
                        if (hasGesture && _follow) setState(() => _follow = false);
                      },
                    ),
                    children: [
                      // Standard OpenStreetMap tiles (no API key), darkened by
                      // inverting their colors.
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.golmulti',
                        tileBuilder: darkModeTileBuilder,
                      ),
                      if (pos != null)
                        MarkerLayer(
                          markers: [
                            Marker(point: pos, width: 44, height: 44, child: const _CarMarker()),
                          ],
                        ),
                      SimpleAttributionLayer.singleLink(
                        text: '© OpenStreetMap',
                        textStyle: const TextStyle(fontSize: 10),
                        backgroundColor: const Color(0x99000000),
                      ),
                    ],
                  )
                : const ColoredBox(color: Color(0xFF111316)),
          ),
          Positioned(top: 12, left: 12, right: widget.showSpeed ? 104 : 12, child: _NavCard()),
          if (widget.showSpeed) const Positioned(top: 12, right: 12, child: _SpeedBubble()),
          if (_sl.trip.status != GpsStatus.active)
            Positioned(
              left: 12,
              bottom: 28,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Sem posição do GPS',
                  style: TextStyle(fontSize: 13, color: G5Theme.textMuted),
                ),
              ),
            ),
          if (!_follow && pos != null)
            Positioned(
              right: 12,
              bottom: 28,
              child: FloatingActionButton.small(
                heroTag: null,
                tooltip: 'Centralizar',
                backgroundColor: G5Theme.surfaceHigh,
                onPressed: _recenter,
                child: const Icon(Icons.my_location),
              ),
            ),
        ],
      ),
    );
  }
}

class _CarMarker extends StatelessWidget {
  const _CarMarker();

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: G5Theme.accent,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 3),
      boxShadow: [BoxShadow(color: G5Theme.accent.withValues(alpha: 0.6), blurRadius: 14)],
    ),
    child: const Icon(Icons.navigation, color: Colors.white, size: 20),
  );
}

class _NavCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final settings = ServiceLocator().settings;
    return Material(
      color: const Color(0xFF1F9D57),
      borderRadius: BorderRadius.circular(16),
      elevation: 6,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.pushNamed(context, '/maps'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              const Icon(Icons.turn_left, size: 34, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Para onde?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    ListenableBuilder(
                      listenable: settings,
                      builder: (context, _) => Text(
                        'Navegar com ${navAppName(settings.navApp)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: Color(0xDDFFFFFF)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Current speed: the car's sensor via OBD-II, else the GPS.
class _SpeedBubble extends StatelessWidget {
  const _SpeedBubble();

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator();
    return ListenableBuilder(
      listenable: Listenable.merge([sl.trip, sl.obd]),
      builder: (context, _) {
        final gps = sl.trip.status == GpsStatus.active ? sl.trip.speedKmh : null;
        final speed = sl.obd.data.speedKmh ?? gps;
        return Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: const Color(0xF0111316),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 3),
            boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 12)],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                speed == null ? '—' : speed.round().toString(),
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1),
              ),
              const Text('km/h', style: TextStyle(fontSize: 12, color: G5Theme.textMuted)),
            ],
          ),
        );
      },
    );
  }
}
