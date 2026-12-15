import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum MaintenanceStatus { ok, soon, overdue, unknown }

/// Manually tracked vehicle data: odometer and oil changes.
///
/// There is no OBD-II link yet, so the driver types in the odometer.
class VehicleService extends ChangeNotifier {
  final SharedPreferences _prefs;
  final DateTime sessionStart;

  /// When the next change is this close, warn the driver.
  static const warnBeforeKm = 1000;

  VehicleService(this._prefs, {DateTime? sessionStart})
    : sessionStart = sessionStart ?? DateTime.now();

  int? get odometerKm => _prefs.getInt('odometerKm');
  int? get lastOilChangeKm => _prefs.getInt('lastOilChangeKm');
  DateTime? get lastOilChangeDate {
    final raw = _prefs.getString('lastOilChangeDate');
    return raw == null ? null : DateTime.tryParse(raw);
  }

  int get oilIntervalKm => _prefs.getInt('oilIntervalKm') ?? 10000;

  int? get nextOilChangeKm => lastOilChangeKm == null ? null : lastOilChangeKm! + oilIntervalKm;

  /// Share of the oil interval already driven (0 = just changed, >1 = overdue).
  double? get oilLifeUsed {
    final last = lastOilChangeKm;
    final odo = odometerKm;
    if (last == null || odo == null) return null;
    return (odo - last) / oilIntervalKm;
  }

  /// No OBD-II reader yet: engine data (RPM, battery, coolant) is unavailable.
  bool get obdConnected => false;

  /// Km left until the next oil change; negative when overdue.
  int? get kmToOilChange =>
      (nextOilChangeKm == null || odometerKm == null) ? null : nextOilChangeKm! - odometerKm!;

  MaintenanceStatus get oilStatus {
    final left = kmToOilChange;
    if (left == null) return MaintenanceStatus.unknown;
    if (left < 0) return MaintenanceStatus.overdue;
    if (left <= warnBeforeKm) return MaintenanceStatus.soon;
    return MaintenanceStatus.ok;
  }

  Duration get sessionDuration => DateTime.now().difference(sessionStart);

  Future<void> setOdometer(int km) async {
    await _prefs.setInt('odometerKm', km);
    notifyListeners();
  }

  Future<void> setOilInterval(int km) async {
    await _prefs.setInt('oilIntervalKm', km);
    notifyListeners();
  }

  /// Records an oil change at [km] (defaults to the current odometer).
  Future<void> registerOilChange({int? km, DateTime? date}) async {
    final at = km ?? odometerKm;
    if (at == null) return;
    await _prefs.setInt('lastOilChangeKm', at);
    await _prefs.setString('lastOilChangeDate', (date ?? DateTime.now()).toIso8601String());
    if (odometerKm == null || at > odometerKm!) await _prefs.setInt('odometerKm', at);
    notifyListeners();
  }
}
