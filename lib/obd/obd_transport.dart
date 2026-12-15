import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

class BtDevice {
  final String name;
  final String address;

  const BtDevice(this.name, this.address);

  /// Most adapters are called "OBDII", "OBD2", "ELM327", "V-LINK"...
  bool get looksLikeObd =>
      RegExp(r'obd|elm|v-?link|vgate|icar|konnwei|scan', caseSensitive: false).hasMatch(name);
}

/// Serial link to the adapter.
abstract class ObdTransport {
  Future<bool> isAvailable();
  Future<bool> isEnabled();
  Future<bool> ensurePermission();
  Future<List<BtDevice>> bondedDevices();
  Future<void> connect(String address);
  Future<void> write(String data);
  Future<void> disconnect();
  Future<void> openSettings();

  /// Raw text received from the adapter.
  Stream<String> get data;

  /// Fires when the link drops.
  Stream<void> get closed;
}

/// Bluetooth Classic (SPP) through the Kotlin channel in MainActivity.
/// Only Android has it; elsewhere [isAvailable] is false.
class PlatformBluetoothTransport implements ObdTransport {
  static const _methods = MethodChannel('g5os/bt');
  static const _events = EventChannel('g5os/bt/events');

  final _data = StreamController<String>.broadcast();
  final _closed = StreamController<void>.broadcast();
  StreamSubscription<dynamic>? _sub;

  bool get _supported => !kIsWeb && Platform.isAndroid;

  void _listen() {
    _sub ??= _events.receiveBroadcastStream().listen((event) {
      final map = event as Map;
      if (map['type'] == 'data') {
        _data.add(map['data'] as String);
      } else if (map['type'] == 'closed') {
        _closed.add(null);
      }
    });
  }

  @override
  Future<bool> isAvailable() async {
    if (!_supported) return false;
    try {
      return await _methods.invokeMethod<bool>('isAvailable') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> isEnabled() async =>
      _supported && (await _methods.invokeMethod<bool>('isEnabled') ?? false);

  @override
  Future<bool> ensurePermission() async =>
      _supported && (await _methods.invokeMethod<bool>('ensurePermission') ?? false);

  @override
  Future<List<BtDevice>> bondedDevices() async {
    final list = await _methods.invokeListMethod<Map>('bondedDevices') ?? const [];
    return [for (final m in list) BtDevice(m['name'] as String, m['address'] as String)];
  }

  @override
  Future<void> connect(String address) async {
    _listen();
    await _methods.invokeMethod('connect', {'address': address});
  }

  @override
  Future<void> write(String data) => _methods.invokeMethod('write', {'data': data});

  @override
  Future<void> disconnect() => _methods.invokeMethod('disconnect');

  @override
  Future<void> openSettings() => _methods.invokeMethod('openSettings');

  @override
  Stream<String> get data => _data.stream;

  @override
  Stream<void> get closed => _closed.stream;
}
