import 'dart:async';

import 'obd_transport.dart';

class ObdException implements Exception {
  final String message;

  const ObdException(this.message);

  @override
  String toString() => message;
}

/// The adapter answers but the car's ECU does not (ignition off, wrong
/// protocol...).
class EcuNotResponding extends ObdException {
  const EcuNotResponding() : super('A central do motor não respondeu. A ignição está ligada?');
}

/// Talks to an ELM327 adapter.
///
/// READ-ONLY BY DESIGN: only adapter setup commands and Mode 01 (current
/// data) requests are allowed. Anything that could change the car (clearing
/// codes, Mode 04, writes to modules) is rejected before reaching the bus.
class Elm327 {
  final ObdTransport _transport;
  final _buffer = StringBuffer();
  Completer<String>? _pending;
  StreamSubscription<String>? _sub;
  Future<void> _queue = Future.value();

  Elm327(this._transport);

  static final _allowed = [
    // Adapter only: reset, echo/linefeeds/spaces/headers off, auto protocol,
    // battery voltage, protocol name, version, adaptive timing, timeout.
    RegExp(r'^AT(Z|E0|L0|S0|H0|SP0|RV|DPN|I|AT1|ST[0-9A-F]{2})$'),
    // Mode 01: show current data.
    RegExp(r'^01[0-9A-F]{2}$'),
  ];

  static bool isAllowed(String command) => _allowed.any((r) => r.hasMatch(command));

  void attach() {
    _sub ??= _transport.data.listen(_onData);
  }

  void detach() {
    _sub?.cancel();
    _sub = null;
    _pending = null;
    _buffer.clear();
  }

  void _onData(String chunk) {
    _buffer.write(chunk);
    final text = _buffer.toString();
    final prompt = text.indexOf('>');
    if (prompt == -1) return;
    _buffer.clear();
    final pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) pending.complete(text.substring(0, prompt));
  }

  /// Sends one command and returns the meaningful response lines.
  /// Commands are queued, never interleaved.
  Future<List<String>> send(String command, {Duration timeout = const Duration(seconds: 4)}) {
    final run = _queue.then((_) => _send(command, timeout));
    _queue = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<List<String>> _send(String command, Duration timeout) async {
    if (!isAllowed(command)) throw ObdException('Comando bloqueado (somente leitura): $command');
    _buffer.clear();
    final completer = _pending = Completer<String>();
    await _transport.write('$command\r');
    try {
      final raw = await completer.future.timeout(timeout);
      return parseLines(raw, command);
    } on TimeoutException {
      _pending = null;
      throw const ObdException('O adaptador não respondeu.');
    }
  }

  static List<String> parseLines(String raw, String command) => raw
      .split(RegExp(r'[\r\n]+'))
      .map((l) => l.trim())
      .where(
        (l) =>
            l.isNotEmpty &&
            l != command && // echo
            !l.startsWith('SEARCHING') &&
            !l.startsWith('BUS INIT'),
      )
      .toList();

  /// Resets the adapter and sets it up. Returns the version, e.g. "ELM327 v1.5".
  Future<String> init() async {
    final reset = await send('ATZ', timeout: const Duration(seconds: 6));
    for (final cmd in ['ATE0', 'ATL0', 'ATS0', 'ATH0', 'ATAT1', 'ATSP0']) {
      await send(cmd);
    }
    return reset.lastWhere((l) => l.toUpperCase().contains('ELM'), orElse: () => 'ELM327');
  }

  /// Mode 01 request. Returns the data bytes, or null if the car doesn't
  /// support that value. Throws [EcuNotResponding] when nothing answers.
  Future<List<int>?> query(int pid, {Duration? timeout}) async {
    final hex = pid.toRadixString(16).padLeft(2, '0').toUpperCase();
    final lines = await send('01$hex', timeout: timeout ?? const Duration(seconds: 4));
    final upper = lines.map((l) => l.toUpperCase()).toList();
    if (upper.any((l) => l.contains('UNABLE TO CONNECT') || l.contains('BUS ERROR'))) {
      throw const EcuNotResponding();
    }
    final prefix = '41$hex';
    for (final line in upper) {
      final compact = line.replaceAll(' ', '');
      if (!compact.startsWith(prefix) || !RegExp(r'^[0-9A-F]+$').hasMatch(compact)) continue;
      final body = compact.substring(prefix.length);
      return [
        for (var i = 0; i + 1 < body.length; i += 2) int.parse(body.substring(i, i + 2), radix: 16),
      ];
    }
    return null; // NO DATA, ?, STOPPED...
  }

  /// Voltage at the OBD socket, measured by the adapter itself (works even
  /// with the ignition off).
  Future<double?> batteryVoltage() async {
    final lines = await send('ATRV');
    for (final l in lines) {
      final m = RegExp(r'(\d+(?:\.\d+)?)\s*V', caseSensitive: false).firstMatch(l);
      if (m != null) return double.parse(m.group(1)!);
    }
    return null;
  }
}
