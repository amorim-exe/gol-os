import 'package:flutter_test/flutter_test.dart';
import 'package:golmulti/service/weather_service.dart';

void main() {
  test('asks Open-Meteo with a rounded position and parses the answer', () async {
    final asked = <Uri>[];
    final w = WeatherService(
      fetch: (uri) async {
        asked.add(uri);
        return {
          'current': {'temperature_2m': 27.6, 'weather_code': 0, 'is_day': 1},
        };
      },
    );
    await w.track(-23.550520, -46.633308);

    expect(asked.single.host, 'api.open-meteo.com');
    expect(asked.single.queryParameters['latitude'], '-23.55');
    expect(asked.single.queryParameters['longitude'], '-46.63');
    expect(w.weather!.temperatureC, 27.6);
    expect(w.weather!.description, 'Ensolarado');
    expect(w.failed, isFalse);

    await w.track(-23.56, -46.64); // moved ~1 km: no new request
    expect(asked, hasLength(1));
    await w.track(-22.90, -43.20); // another city
    expect(asked, hasLength(2));
    w.dispose();
  });

  test('keeps the last reading and flags the failure without internet', () async {
    var online = true;
    final w = WeatherService(
      fetch: (uri) async {
        if (!online) throw Exception('offline');
        return {
          'current': {'temperature_2m': 18, 'weather_code': 63, 'is_day': 0},
        };
      },
    );
    await w.track(-23.55, -46.63);
    expect(w.weather!.description, 'Chuva');

    online = false;
    await w.refresh();
    expect(w.failed, isTrue);
    expect(w.weather!.temperatureC, 18);
    w.dispose();
  });
}
