import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// A track another app is playing: the head unit's Bluetooth music (phone
/// audio), Spotify, a radio app...
class ExternalTrack {
  final String packageName;
  final String appName;
  final String title;
  final String artist;
  final String album;
  final Duration? duration;
  final bool playing;
  final bool canSkipNext;
  final bool canSkipPrevious;
  final Uint8List? art;

  /// Position when this snapshot was taken, and when.
  final Duration position;
  final DateTime receivedAt;

  const ExternalTrack({
    required this.packageName,
    required this.appName,
    required this.title,
    this.artist = '',
    this.album = '',
    this.duration,
    this.playing = false,
    this.canSkipNext = true,
    this.canSkipPrevious = true,
    this.art,
    this.position = Duration.zero,
    required this.receivedAt,
  });

  /// Current position, extrapolated while playing.
  Duration positionAt(DateTime now) {
    var p = position;
    if (playing) p += now.difference(receivedAt);
    final d = duration;
    if (d != null && p > d) p = d;
    return p;
  }

  /// "Música BT", "Bluetooth Music"... the phone's audio over Bluetooth.
  bool get isBluetooth =>
      RegExp(r'bt|bluetooth|a2dp', caseSensitive: false).hasMatch('$packageName $appName');
}

/// Platform side: Android media sessions (see ExternalMedia.kt).
abstract class ExternalMediaSource {
  Future<bool> isSupported();
  Future<void> openAccessSettings();
  Future<void> refresh();
  Future<void> command(String action, {int? positionMs});

  /// Raw events: {"access": bool, ...track fields}.
  Stream<Map<Object?, Object?>> get events;
}

class PlatformExternalMedia implements ExternalMediaSource {
  static const _methods = MethodChannel('g5os/media');
  static const _events = EventChannel('g5os/media/events');

  bool get _android => !kIsWeb && Platform.isAndroid;

  @override
  Future<bool> isSupported() async => _android;

  @override
  Future<void> openAccessSettings() => _methods.invokeMethod('openAccessSettings');

  @override
  Future<void> refresh() => _methods.invokeMethod('refresh');

  @override
  Future<void> command(String action, {int? positionMs}) =>
      _methods.invokeMethod('command', {'action': action, 'positionMs': ?positionMs});

  @override
  Stream<Map<Object?, Object?>> get events =>
      _events.receiveBroadcastStream().map((e) => e as Map<Object?, Object?>);
}
