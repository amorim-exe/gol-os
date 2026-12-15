import 'package:material_ui/material_ui.dart';

import '../system/system_controls.dart';

/// An app the notch can open, if it is installed on the head unit.
class QuickApp {
  final String package;
  final String name;
  final IconData icon;
  final Color color;

  const QuickApp(this.package, this.name, this.icon, this.color);
}

const knownApps = [
  QuickApp('com.waze', 'Waze', Icons.navigation, Color(0xFF33CCFF)),
  QuickApp('com.google.android.apps.maps', 'Maps', Icons.map, Color(0xFF34A853)),
  QuickApp('com.spotify.music', 'Spotify', Icons.graphic_eq, Color(0xFF1DB954)),
  QuickApp(
    'com.google.android.apps.youtube.music',
    'YT Music',
    Icons.play_circle,
    Color(0xFFFF0033),
  ),
  QuickApp('com.google.android.youtube', 'YouTube', Icons.smart_display, Color(0xFFFF0000)),
  QuickApp('com.deezer.android.app', 'Deezer', Icons.equalizer, Color(0xFFA238FF)),
];

/// Volume, brightness and installed apps for the notch.
class SystemService extends ChangeNotifier {
  final SystemControls _controls;

  bool _supported = false;
  (int, int)? _volume;
  double? _brightness;
  List<QuickApp> _apps = const [];

  SystemService(this._controls);

  bool get supported => _supported;

  /// (current, max), null when unknown.
  (int, int)? get volume => _volume;
  double? get brightness => _brightness;
  List<QuickApp> get apps => _apps;

  /// Reads the current state; called when the notch opens.
  Future<void> refresh() async {
    try {
      _supported = await _controls.isSupported();
      if (!_supported) return;
      _volume = await _controls.volume();
      _brightness = await _controls.brightness();
      final installed = (await _controls.installedApps([
        for (final a in knownApps) a.package,
      ])).toSet();
      _apps = [
        for (final a in knownApps)
          if (installed.contains(a.package)) a,
      ];
    } catch (_) {
      // Keeps whatever was read; the controls just stay as they were.
    } finally {
      notifyListeners();
    }
  }

  Future<void> changeVolume({required bool up}) async {
    if (!_supported) return;
    _volume = await _controls.changeVolume(up: up);
    notifyListeners();
  }

  /// Brightness in steps of 20%, never fully dark.
  Future<void> changeBrightness({required bool up}) async {
    if (!_supported) return;
    final now = _brightness ?? 1.0;
    final next = ((now * 5).round() + (up ? 1 : -1)).clamp(1, 5) / 5;
    _brightness = await _controls.setBrightness(next);
    notifyListeners();
  }

  Future<bool> launch(QuickApp app) => _controls.launchApp(app.package);
}
