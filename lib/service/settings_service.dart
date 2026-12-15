import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum NavApp { googleMaps, waze }

/// Home screen layouts: the full dashboard, or a big map with media.
enum DashboardLayout { classic, map }

/// User preferences, saved on the device.
class SettingsService extends ChangeNotifier {
  final SharedPreferences _prefs;

  SettingsService(this._prefs);

  bool get use24h => _prefs.getBool('use24h') ?? true;
  String get city => _prefs.getString('city') ?? 'São Paulo';
  bool get keepScreenOn => _prefs.getBool('keepScreenOn') ?? true;
  NavApp get navApp => NavApp.values.byName(_prefs.getString('navApp') ?? NavApp.googleMaps.name);
  String get homeAddress => _prefs.getString('homeAddress') ?? '';
  String get workAddress => _prefs.getString('workAddress') ?? '';
  DashboardLayout get dashboardLayout => DashboardLayout.values.firstWhere(
    (l) => l.name == _prefs.getString('dashboardLayout'),
    orElse: () => DashboardLayout.classic,
  );

  Future<void> setUse24h(bool v) => _set(() => _prefs.setBool('use24h', v));
  Future<void> setCity(String v) => _set(() => _prefs.setString('city', v.trim()));
  Future<void> setKeepScreenOn(bool v) => _set(() => _prefs.setBool('keepScreenOn', v));
  Future<void> setNavApp(NavApp v) => _set(() => _prefs.setString('navApp', v.name));
  Future<void> setHomeAddress(String v) => _set(() => _prefs.setString('homeAddress', v.trim()));
  Future<void> setWorkAddress(String v) => _set(() => _prefs.setString('workAddress', v.trim()));
  Future<void> setDashboardLayout(DashboardLayout v) =>
      _set(() => _prefs.setString('dashboardLayout', v.name));

  Future<void> _set(Future<bool> Function() write) async {
    await write();
    notifyListeners();
  }
}
