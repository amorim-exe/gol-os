import 'package:flutter/services.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'app.dart';
import 'service/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // just_audio has no Windows backend of its own: use media_kit there.
  // Android keeps its native player.
  JustAudioMediaKit.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  // Full screen: the head unit is the whole display.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final sl = ServiceLocator();
  await sl.init();
  sl.trip.start(); // GPS: asks for location permission on first run
  sl.obd.autoConnect(); // reconnects to the last OBD-II adapter, if any
  sl.externalMedia.start(); // phone music over Bluetooth, Spotify...

  // Weather for the map layout, where the car is (rounded to ~1 km).
  void followWeather() {
    final at = sl.trip.position;
    if (at != null) sl.weather.track(at.latitude, at.longitude);
  }

  sl.trip.addListener(followWeather);

  void applyWakelock() => WakelockPlus.toggle(enable: sl.settings.keepScreenOn);
  applyWakelock();
  sl.settings.addListener(applyWakelock);

  runApp(const G5OS());
}
