import 'dart:async';

import 'package:golmulti/obd/obd_transport.dart';

/// Simulates an ELM327 adapter plugged into a car.
class FakeElm implements ObdTransport {
  bool available;
  bool ecuOn;
  final sent = <String>[];
  final _data = StreamController<String>.broadcast();
  final _closed = StreamController<void>.broadcast();

  /// Mode 01 answers, without the "41xx" prefix.
  final answers = <String, String>{
    '00': 'BE1FA813', // supports 01, 04, 05, 0C, 0D, 0F, 11...
    '01': '8203', // check engine ON, 2 codes... (0x82 => MIL + 2)
    '04': '80', // ~50%
    '05': '7B', // 123 - 40 = 83 °C
    '0C': '1AF8', // (26*256+248)/4 = 1726 rpm
    '0D': '3C', // 60 km/h
    '0F': '41', // 25 °C
    '11': '33', // 20%
  };

  FakeElm({this.available = true, this.ecuOn = true});

  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<bool> isEnabled() async => true;
  @override
  Future<bool> ensurePermission() async => true;
  @override
  Future<List<BtDevice>> bondedDevices() async => const [
    BtDevice('Fone JBL', '11:11'),
    BtDevice('OBDII', 'AA:BB'),
  ];
  @override
  Future<void> connect(String address) async {}
  @override
  Future<void> disconnect() async {}
  @override
  Future<void> openSettings() async {}
  @override
  Stream<String> get data => _data.stream;
  @override
  Stream<void> get closed => _closed.stream;

  void dropLink() => _closed.add(null);

  @override
  Future<void> write(String raw) async {
    final cmd = raw.trim();
    sent.add(cmd);
    String reply;
    if (cmd == 'ATZ') {
      reply = 'ATZ\r\rELM327 v1.5';
    } else if (cmd == 'ATRV') {
      reply = '14.2V';
    } else if (cmd.startsWith('AT')) {
      reply = 'OK';
    } else if (!ecuOn) {
      reply = 'SEARCHING...\rUNABLE TO CONNECT';
    } else {
      final pid = cmd.substring(2);
      final a = answers[pid];
      reply = a == null ? 'NO DATA' : '41$pid$a';
    }
    // Answer in two chunks, like a real serial link.
    scheduleMicrotask(() {
      _data.add('$reply\r');
      _data.add('\r>');
    });
  }
}
