import 'dart:async';

import 'package:golmulti/media/external_media.dart';

class FakeExternalMedia implements ExternalMediaSource {
  final bool supported;
  final controller = StreamController<Map<Object?, Object?>>.broadcast();
  final commands = <String>[];
  int settingsOpened = 0;

  FakeExternalMedia({this.supported = true});

  @override
  Future<bool> isSupported() async => supported;
  @override
  Future<void> openAccessSettings() async => settingsOpened++;
  @override
  Future<void> refresh() async {}
  @override
  Future<void> command(String action, {int? positionMs}) async =>
      commands.add(positionMs == null ? action : '$action:$positionMs');
  @override
  Stream<Map<Object?, Object?>> get events => controller.stream;

  /// What the head unit's Bluetooth music app reports while the phone plays.
  static Map<Object?, Object?> bluetoothTrack({bool playing = true}) => {
    'access': true,
    'package': 'com.android.bluetooth',
    'app': 'Música BT',
    'title': 'Tempo Perdido',
    'artist': 'Legião Urbana',
    'album': 'Dois',
    'durationMs': 300000,
    'positionMs': 60000,
    'playing': playing,
    'actions': 16 | 32 | 512, // previous, next, play/pause
    'artKey': 'bt|Tempo Perdido|Dois',
  };
}
