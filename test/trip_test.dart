import 'package:flutter_test/flutter_test.dart';
import 'package:golmulti/service/trip_service.dart';

import 'fake_location.dart';

void main() {
  final t0 = DateTime(2026, 12, 15, 8);

  // ~0.001° of latitude is ~111 m.
  TripSample at(int seconds, double lat, {double speed = -1, double accuracy = 5}) => TripSample(
    latitude: lat,
    longitude: -46.63,
    speedMps: speed,
    accuracy: accuracy,
    time: t0.add(Duration(seconds: seconds)),
  );

  test('haversine distance', () {
    expect(TripService.distanceMeters(-23.55, -46.63, -23.551, -46.63), closeTo(111.2, 0.5));
  });

  test('accumulates distance, max and moving average', () {
    final trip = TripService(null);
    trip.addSample(at(0, -23.550, speed: 0));
    trip.addSample(at(10, -23.551, speed: 11)); // ~111 m in 10 s, ~40 km/h
    trip.addSample(at(20, -23.552, speed: 22)); // ~79 km/h
    expect(trip.distanceKm, closeTo(0.222, 0.002));
    expect(trip.speedKmh, closeTo(79.2, 0.1));
    expect(trip.maxKmh, closeTo(79.2, 0.1));
    expect(trip.movingTime, const Duration(seconds: 20));
    expect(trip.averageKmh, closeTo(40, 0.5));
    expect(trip.status, GpsStatus.active);
  });

  test('derives speed from positions when the GPS reports none', () {
    final trip = TripService(null);
    trip.addSample(at(0, -23.550));
    trip.addSample(at(10, -23.551));
    expect(trip.speedKmh, closeTo(40, 0.5));
  });

  test('ignores jitter while parked and inaccurate fixes', () {
    final trip = TripService(null);
    trip.addSample(at(0, -23.55, speed: 0));
    trip.addSample(at(10, -23.55001, speed: 0.3)); // ~1 km/h: stopped
    trip.addSample(at(20, -23.56, speed: 15, accuracy: 80)); // bad fix
    expect(trip.distanceKm, 0);
    expect(trip.movingTime, Duration.zero);
    expect(trip.averageKmh, 0);
  });

  test('reports permission problems', () async {
    final trip = TripService(FakeLocation(GpsStatus.denied));
    await trip.start();
    expect(trip.status, GpsStatus.denied);
    expect(TripService(null)..start(), isA<TripService>());
  });

  test('streams positions from the provider', () async {
    final loc = FakeLocation();
    final trip = TripService(loc);
    await trip.start();
    expect(trip.status, GpsStatus.searching);
    loc.controller.add(at(0, -23.55, speed: 10));
    await Future<void>.delayed(Duration.zero);
    expect(trip.status, GpsStatus.active);
    expect(trip.speedKmh, closeTo(36, 0.1));
    trip.dispose();
  });
}
