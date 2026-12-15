import 'dart:async';

import 'package:golmulti/service/trip_service.dart';

class FakeLocation implements LocationProvider {
  final GpsStatus result;
  final controller = StreamController<TripSample>.broadcast();

  FakeLocation([this.result = GpsStatus.searching]);

  @override
  Future<GpsStatus> prepare() async => result;

  @override
  Stream<TripSample> positions() => controller.stream;
}
