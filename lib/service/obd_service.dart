import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../obd/elm327.dart';
import '../obd/obd_transport.dart';
import '../obd/pids.dart';

enum ObdState {
  /// No Bluetooth Classic here (e.g. running on Windows).
  unavailable,
  disconnected,
  connecting,

  /// Adapter connected, but the engine computer isn't answering.
  noEcu,
  connected,
}

/// Latest readings. Null means "not read" or "not supported by this car".
class ObdData {
  final double? rpm;
  final double? speedKmh;
  final double? coolantC;
  final double? batteryV;
  final double? loadPct;
  final double? throttlePct;
  final double? intakeC;
  final bool? checkEngine;
  final int? troubleCodes;

  const ObdData({
    this.rpm,
    this.speedKmh,
    this.coolantC,
    this.batteryV,
    this.loadPct,
    this.throttlePct,
    this.intakeC,
    this.checkEngine,
    this.troubleCodes,
  });

  static const empty = ObdData();
}

/// Reads live engine data from an ELM327 Bluetooth adapter. Read-only: see
/// [Elm327] for the command whitelist.
class ObdService extends ChangeNotifier {
  final ObdTransport _transport;
  final SharedPreferences _prefs;
  late final Elm327 _elm = Elm327(_transport);
  StreamSubscription<void>? _closedSub;
  Timer? _retry;
  int _generation = 0;
  int _cycle = 0;
  bool _userDisconnected = false;

  /// Pause between polling rounds, so the car's bus isn't flooded.
  static const pollGap = Duration(milliseconds: 150);
  static const retryEvery = Duration(seconds: 20);

  ObdState _state = ObdState.disconnected;
  String? _error;
  String? _adapterVersion;
  Set<int> _supported = {};
  ObdData _data = ObdData.empty;

  ObdService(this._transport, this._prefs);

  ObdState get state => _state;
  bool get connected => _state == ObdState.connected;
  String? get error => _error;
  String? get adapterVersion => _adapterVersion;
  ObdData get data => _data;
  String? get savedAddress => _prefs.getString('obdAddress');
  String? get savedName => _prefs.getString('obdName');

  Future<bool> isAvailable() async {
    try {
      return await _transport.isAvailable();
    } catch (_) {
      return false;
    }
  }

  /// Paired devices, adapters first.
  Future<List<BtDevice>> pairedDevices() async {
    if (!await _transport.ensurePermission()) {
      throw const ObdException('Permita o acesso ao Bluetooth para o G5 OS.');
    }
    if (!await _transport.isEnabled()) {
      throw const ObdException('Ligue o Bluetooth da central.');
    }
    final list = [...await _transport.bondedDevices()];
    list.sort((a, b) => (b.looksLikeObd ? 1 : 0) - (a.looksLikeObd ? 1 : 0));
    return list;
  }

  Future<void> openBluetoothSettings() => _transport.openSettings();

  /// Reconnects to the last adapter, if any. Called at startup.
  Future<void> autoConnect() async {
    if (!await isAvailable()) {
      _set(ObdState.unavailable);
      return;
    }
    final address = savedAddress;
    if (address == null) return;
    await connect(BtDevice(savedName ?? address, address));
  }

  Future<void> connect(BtDevice device, {bool poll = true}) async {
    _retry?.cancel();
    _userDisconnected = false;
    final gen = ++_generation;
    _error = null;
    _set(ObdState.connecting);
    try {
      if (!await _transport.ensurePermission()) {
        throw const ObdException('Permita o acesso ao Bluetooth para o G5 OS.');
      }
      await _transport.connect(device.address);
      _closedSub ??= _transport.closed.listen((_) => _onLinkLost());
      _elm.attach();
      _adapterVersion = await _elm.init();
      await _prefs.setString('obdAddress', device.address);
      await _prefs.setString('obdName', device.name);
      if (gen != _generation) return;
      await _detectEcu();
      if (poll) unawaited(_run(gen));
    } catch (e) {
      if (gen != _generation) return;
      _error = e is ObdException ? e.message : 'Não foi possível conectar ao ${device.name}.';
      await _dropLink();
      _set(ObdState.disconnected);
      _scheduleRetry();
    }
  }

  Future<void> disconnect({bool forget = false}) async {
    _userDisconnected = true;
    _generation++;
    _retry?.cancel();
    await _dropLink();
    if (forget) {
      await _prefs.remove('obdAddress');
      await _prefs.remove('obdName');
    }
    _error = null;
    _set(ObdState.disconnected);
  }

  Future<void> _detectEcu() async {
    try {
      final bitmap = await _elm.query(Pid.supported00, timeout: const Duration(seconds: 12));
      if (bitmap == null) throw const EcuNotResponding();
      _supported = Pid.supportedOf(0, bitmap);
      _error = null;
      _set(ObdState.connected);
    } on EcuNotResponding catch (e) {
      _error = e.message;
      _data = ObdData(batteryV: await _safeVoltage());
      _set(ObdState.noEcu);
    }
  }

  Future<void> _run(int gen) async {
    var failures = 0;
    while (gen == _generation) {
      try {
        if (_state == ObdState.noEcu) {
          await Future<void>.delayed(const Duration(seconds: 5));
          if (gen != _generation) return;
          await _detectEcu();
          continue;
        }
        await pollOnce();
        failures = 0;
      } on EcuNotResponding catch (e) {
        _error = e.message;
        _data = ObdData.empty;
        _set(ObdState.noEcu);
      } on ObdException {
        if (++failures >= 3) {
          _onLinkLost();
          return;
        }
      }
      await Future<void>.delayed(pollGap);
    }
  }

  bool _wants(int pid) => _supported.isEmpty || _supported.contains(pid);

  /// One polling round. RPM and speed every round; the slow-changing values
  /// every 5th round; the check-engine status every 50th.
  @visibleForTesting
  Future<void> pollOnce() async {
    final cycle = _cycle++;
    final d = _data;
    final rpm = Pid.rpmOf(await _elm.query(Pid.rpm));
    final speed = Pid.speedOf(await _elm.query(Pid.speed));

    var coolant = d.coolantC, battery = d.batteryV, load = d.loadPct;
    var throttle = d.throttlePct, intake = d.intakeC;
    var checkEngine = d.checkEngine, codes = d.troubleCodes;

    if (cycle % 5 == 0) {
      if (_wants(Pid.coolantTemp)) coolant = Pid.tempOf(await _elm.query(Pid.coolantTemp));
      battery = await _safeVoltage();
      if (_wants(Pid.engineLoad)) load = Pid.percentOf(await _elm.query(Pid.engineLoad));
      if (_wants(Pid.throttle)) throttle = Pid.percentOf(await _elm.query(Pid.throttle));
      if (_wants(Pid.intakeTemp)) intake = Pid.tempOf(await _elm.query(Pid.intakeTemp));
    }
    if (cycle % 50 == 0 && _wants(Pid.status)) {
      final s = Pid.statusOf(await _elm.query(Pid.status));
      checkEngine = s?.$1;
      codes = s?.$2;
    }

    _data = ObdData(
      rpm: rpm,
      speedKmh: speed,
      coolantC: coolant,
      batteryV: battery,
      loadPct: load,
      throttlePct: throttle,
      intakeC: intake,
      checkEngine: checkEngine,
      troubleCodes: codes,
    );
    notifyListeners();
  }

  Future<double?> _safeVoltage() async {
    try {
      return await _elm.batteryVoltage();
    } on ObdException {
      return null;
    }
  }

  void _onLinkLost() {
    _generation++;
    _elm.detach();
    _data = ObdData.empty;
    if (_state == ObdState.disconnected) return;
    _error = 'Conexão com o adaptador perdida.';
    _set(ObdState.disconnected);
    _scheduleRetry();
  }

  Future<void> _dropLink() async {
    _elm.detach();
    _data = ObdData.empty;
    try {
      await _transport.disconnect();
    } catch (_) {}
  }

  void _scheduleRetry() {
    if (_userDisconnected || savedAddress == null) return;
    _retry?.cancel();
    _retry = Timer(retryEvery, () {
      if (_state == ObdState.disconnected && !_userDisconnected) autoConnect();
    });
  }

  void _set(ObdState s) {
    _state = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _generation++;
    _retry?.cancel();
    _closedSub?.cancel();
    _elm.detach();
    super.dispose();
  }
}
