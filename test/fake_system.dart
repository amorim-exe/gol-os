import 'package:golmulti/system/system_controls.dart';

class FakeSystem implements SystemControls {
  final bool supported;
  final Set<String> installed;
  int vol = 7;
  double bright = 0.6;
  final launched = <String>[];

  FakeSystem({this.supported = true, this.installed = const {'com.waze', 'com.spotify.music'}});

  @override
  Future<bool> isSupported() async => supported;
  @override
  Future<(int, int)> volume() async => (vol, 15);
  @override
  Future<(int, int)> changeVolume({required bool up}) async {
    vol = (vol + (up ? 1 : -1)).clamp(0, 15);
    return (vol, 15);
  }

  @override
  Future<double> brightness() async => bright;
  @override
  Future<double> setBrightness(double value) async => bright = value;
  @override
  Future<List<String>> installedApps(List<String> packages) async =>
      packages.where(installed.contains).toList();
  @override
  Future<bool> launchApp(String package) async {
    launched.add(package);
    return installed.contains(package);
  }
}
