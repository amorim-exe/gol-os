import 'package:geolocator/geolocator.dart';

import 'trip_service.dart';

/// Device GPS through the geolocator plugin.
class GeolocatorProvider implements LocationProvider {
  @override
  Future<GpsStatus> prepare() async {
    if (!await Geolocator.isLocationServiceEnabled()) return GpsStatus.off;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.always || LocationPermission.whileInUse => GpsStatus.searching,
      LocationPermission.unableToDetermine => GpsStatus.unavailable,
      _ => GpsStatus.denied,
    };
  }

  @override
  Stream<TripSample> positions() =>
      Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.bestForNavigation),
      ).map(
        (p) => TripSample(
          latitude: p.latitude,
          longitude: p.longitude,
          speedMps: p.speed,
          accuracy: p.accuracy,
          time: p.timestamp,
        ),
      );
}
