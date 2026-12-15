import 'dart:io';

import 'package:flutter/services.dart';

/// Volume, brightness and app launching on the head unit.
abstract class SystemControls {
  Future<bool> isSupported();

  /// (current, max) media volume.
  Future<(int, int)> volume();
  Future<(int, int)> changeVolume({required bool up});

  /// 0..1
  Future<double> brightness();
  Future<double> setBrightness(double value);

  /// Which of [packages] are installed and can be opened.
  Future<List<String>> installedApps(List<String> packages);
  Future<bool> launchApp(String package);
}

class PlatformSystemControls implements SystemControls {
  static const _channel = MethodChannel('g5os/system');

  @override
  Future<bool> isSupported() async => Platform.isAndroid;

  (int, int) _vol(Object? m) {
    final map = (m as Map?) ?? const {};
    return ((map['current'] as int?) ?? 0, (map['max'] as int?) ?? 15);
  }

  @override
  Future<(int, int)> volume() async => _vol(await _channel.invokeMethod('volume'));

  @override
  Future<(int, int)> changeVolume({required bool up}) async =>
      _vol(await _channel.invokeMethod('changeVolume', {'up': up}));

  @override
  Future<double> brightness() async => (await _channel.invokeMethod<double>('brightness')) ?? 1.0;

  @override
  Future<double> setBrightness(double value) async =>
      (await _channel.invokeMethod<double>('setBrightness', {'value': value})) ?? value;

  @override
  Future<List<String>> installedApps(List<String> packages) async =>
      ((await _channel.invokeMethod<List<Object?>>('installedApps', {'packages': packages})) ??
              const [])
          .whereType<String>()
          .toList();

  @override
  Future<bool> launchApp(String package) async =>
      (await _channel.invokeMethod<bool>('launchApp', {'package': package})) ?? false;
}
