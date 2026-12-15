import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'app.dart';
import 'service/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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

  void applyWakelock() => WakelockPlus.toggle(enable: sl.settings.keepScreenOn);
  applyWakelock();
  sl.settings.addListener(applyWakelock);

  runApp(const G5OS());
}
