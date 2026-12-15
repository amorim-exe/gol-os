import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// One GPS fix.
class TripSample {
  final double latitude;
  final double longitude;

  /// Ground speed reported by the GPS in m/s; negative when unknown.
  final double speedMps;

  /// Horizontal accuracy in meters.
  final double accuracy;
  final DateTime time;

  const TripSample({
    required this.latitude,
    required this.longitude,
    required this.time,
    this.speedMps = -1,
    this.accuracy = 0,
  });
}

enum GpsStatus { starting, searching, active, denied, off, unavailable }

/// Where positions come from: the device GPS in the app, a fake in tests.
abstract class LocationProvider {
  /// Asks for permission and checks the service. Returns [GpsStatus.searching]
  /// when positions can be streamed.
  Future<GpsStatus> prepare();
  Stream<TripSample> positions();
}

/// Live trip computer fed by the GPS: speed, distance, average and max.
class TripService extends ChangeNotifier {
  final LocationProvider? _provider;
  final DateTime startedAt;
  StreamSubscription<TripSample>? _sub;

  /// Fixes worse than this don't count towards distance (GPS jitter).
  static const maxAccuracyM = 30.0;

  /// Below this the car is considered stopped.
  static const movingKmh = 3.0;

  GpsStatus _status = GpsStatus.starting;
  TripSample? _last;
  double _distanceM = 0;
  double _speedKmh = 0;
  double _maxKmh = 0;
  Duration _moving = Duration.zero;

  TripService(this._provider, {DateTime? startedAt}) : startedAt = startedAt ?? DateTime.now();

  GpsStatus get status => _status;
  TripSample? get position => _last;
  double get speedKmh => _speedKmh;
  double get maxKmh => _maxKmh;
  double get distanceKm => _distanceM / 1000;
  Duration get movingTime => _moving;
  Duration get elapsed => DateTime.now().difference(startedAt);

  /// Average while moving, so traffic lights don't drag it down.
  double get averageKmh => _moving.inSeconds == 0 ? 0 : _distanceM / _moving.inSeconds * 3.6;

  Future<void> start() async {
    final provider = _provider;
    if (provider == null) {
      _setStatus(GpsStatus.unavailable);
      return;
    }
    GpsStatus prepared;
    try {
      prepared = await provider.prepare();
    } catch (_) {
      prepared = GpsStatus.unavailable;
    }
    _setStatus(prepared);
    if (prepared != GpsStatus.searching) return;
    await _sub?.cancel();
    _sub = provider.positions().listen(
      addSample,
      onError: (_) => _setStatus(GpsStatus.unavailable),
    );
  }

  @visibleForTesting
  void addSample(TripSample s) {
    final prev = _last;
    var speed = s.speedMps >= 0 ? s.speedMps * 3.6 : 0.0;

    if (prev != null && s.accuracy <= maxAccuracyM) {
      final dt = s.time.difference(prev.time);
      final d = distanceMeters(prev.latitude, prev.longitude, s.latitude, s.longitude);
      if (s.speedMps < 0 && dt.inMilliseconds > 0) {
        speed = d / dt.inMilliseconds * 3600;
      }
      if (!dt.isNegative && speed >= movingKmh) {
        _distanceM += d;
        _moving += dt;
      }
    }
    if (speed < movingKmh) speed = 0;

    _speedKmh = speed;
    if (speed > _maxKmh) _maxKmh = speed;
    _last = s;
    _status = GpsStatus.active;
    notifyListeners();
  }

  void _setStatus(GpsStatus s) {
    if (s == _status) return;
    _status = s;
    notifyListeners();
  }

  /// Great-circle distance (haversine) in meters.
  static double distanceMeters(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371000.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLon = rad(lon2 - lon1);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
    return 2 * r * math.asin(math.sqrt(a));
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
