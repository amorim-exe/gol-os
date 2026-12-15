import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Current conditions, from Open-Meteo (free, no API key).
class Weather {
  final double temperatureC;

  /// WMO weather code.
  final int code;
  final bool isDay;
  final DateTime fetchedAt;

  const Weather({
    required this.temperatureC,
    required this.code,
    required this.isDay,
    required this.fetchedAt,
  });

  String get description => switch (code) {
    0 => isDay ? 'Ensolarado' : 'Céu limpo',
    1 || 2 => 'Poucas nuvens',
    3 => 'Nublado',
    45 || 48 => 'Neblina',
    >= 51 && <= 57 => 'Garoa',
    >= 61 && <= 67 => 'Chuva',
    >= 71 && <= 77 || 85 || 86 => 'Neve',
    >= 80 && <= 82 => 'Pancadas de chuva',
    >= 95 => 'Tempestade',
    _ => 'Tempo instável',
  };
}

typedef JsonFetcher = Future<Map<String, dynamic>> Function(Uri uri);

Future<Map<String, dynamic>> _httpGetJson(Uri uri) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final req = await client.getUrl(uri);
    final res = await req.close().timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}', uri: uri);
    return jsonDecode(await res.transform(utf8.decoder).join()) as Map<String, dynamic>;
  } finally {
    client.close();
  }
}

/// Refreshes the weather every 30 minutes for the given position.
class WeatherService extends ChangeNotifier {
  final JsonFetcher _fetch;
  Timer? _timer;
  Weather? _weather;
  bool _failed = false;
  (double, double)? _where;

  static const refreshEvery = Duration(minutes: 30);

  WeatherService({JsonFetcher? fetch}) : _fetch = fetch ?? _httpGetJson;

  Weather? get weather => _weather;

  /// True when the last attempt failed (usually no internet).
  bool get failed => _failed;

  /// Coordinates are rounded to ~1 km: enough for weather, less precise
  /// than the car's real position.
  static Uri uriFor(double lat, double lon) => Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': lat.toStringAsFixed(2),
    'longitude': lon.toStringAsFixed(2),
    'current': 'temperature_2m,weather_code,is_day',
    'timezone': 'auto',
  });

  /// Starts (or moves) the periodic refresh. Moving less than ~5 km
  /// doesn't trigger a new request.
  Future<void> track(double lat, double lon) async {
    final old = _where;
    if (old != null && (old.$1 - lat).abs() < 0.05 && (old.$2 - lon).abs() < 0.05 && !_failed) {
      return;
    }
    _where = (lat, lon);
    _timer?.cancel();
    _timer = Timer.periodic(refreshEvery, (_) => refresh());
    await refresh();
  }

  Future<void> refresh() async {
    final where = _where;
    if (where == null) return;
    try {
      final json = await _fetch(uriFor(where.$1, where.$2));
      final current = json['current'] as Map<String, dynamic>;
      _weather = Weather(
        temperatureC: (current['temperature_2m'] as num).toDouble(),
        code: (current['weather_code'] as num).toInt(),
        isDay: current['is_day'] == 1,
        fetchedAt: DateTime.now(),
      );
      _failed = false;
    } catch (_) {
      _failed = true;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
