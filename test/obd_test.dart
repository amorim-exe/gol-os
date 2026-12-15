import 'package:flutter_test/flutter_test.dart';
import 'package:golmulti/obd/elm327.dart';
import 'package:golmulti/obd/obd_transport.dart';
import 'package:golmulti/obd/pids.dart';
import 'package:golmulti/service/obd_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_obd.dart';

void main() {
  group('Elm327 safety', () {
    test('allows only setup and Mode 01 reads', () {
      for (final ok in ['ATZ', 'ATE0', 'ATSP0', 'ATRV', '010C', '0100', '0101']) {
        expect(Elm327.isAllowed(ok), isTrue, reason: ok);
      }
      // Clear codes, read/clear freeze frames, actuator tests, raw CAN, programming...
      for (final bad in [
        '04',
        '03',
        '0902',
        '2E1234',
        '3101',
        'ATSH7E0',
        'ATMA',
        '010C\r04',
        'ATZ;04',
      ]) {
        expect(Elm327.isAllowed(bad), isFalse, reason: bad);
      }
    });

    test('refuses to send a blocked command', () async {
      final fake = FakeElm();
      final elm = Elm327(fake)..attach();
      await expectLater(elm.send('04'), throwsA(isA<ObdException>()));
      expect(fake.sent, isEmpty);
    });
  });

  group('Elm327 protocol', () {
    test('parses echo, SEARCHING and prompt', () {
      expect(Elm327.parseLines('010C\rSEARCHING...\r410C1AF8\r\r', '010C'), ['410C1AF8']);
    });

    test('init and queries', () async {
      final fake = FakeElm();
      final elm = Elm327(fake)..attach();
      expect(await elm.init(), 'ELM327 v1.5');
      expect(fake.sent, containsAllInOrder(['ATZ', 'ATE0', 'ATSP0']));
      expect(Pid.rpmOf(await elm.query(Pid.rpm)), 1726);
      expect(Pid.speedOf(await elm.query(Pid.speed)), 60);
      expect(Pid.tempOf(await elm.query(Pid.coolantTemp)), 83);
      expect(await elm.query(0x2F), isNull); // NO DATA: not supported
      expect(await elm.batteryVoltage(), 14.2);
    });

    test('ignition off is reported as ECU not responding', () async {
      final elm = Elm327(FakeElm(ecuOn: false))..attach();
      await elm.init();
      await expectLater(elm.query(Pid.rpm), throwsA(isA<EcuNotResponding>()));
    });

    test('decodes supported PIDs and the check engine status', () {
      final s = Pid.supportedOf(0, [0xBE, 0x1F, 0xA8, 0x13]);
      expect(s, containsAll([0x01, 0x04, 0x05, 0x0C, 0x0D, 0x0F, 0x11, 0x20]));
      expect(s.contains(0x02), isFalse);
      expect(Pid.statusOf([0x82]), (true, 2));
      expect(Pid.statusOf([0x00]), (false, 0));
      expect(Pid.percentOf([0xFF]), 100);
    });
  });

  group('ObdService', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    test('connects, reads live data and remembers the adapter', () async {
      final fake = FakeElm();
      final obd = ObdService(fake, prefs);
      final devices = await obd.pairedDevices();
      expect(devices.first.name, 'OBDII', reason: 'adapters listed first');

      await obd.connect(devices.first, poll: false);
      expect(obd.state, ObdState.connected);
      expect(obd.adapterVersion, 'ELM327 v1.5');
      expect(obd.savedAddress, 'AA:BB');

      await obd.pollOnce();
      final d = obd.data;
      expect(d.rpm, 1726);
      expect(d.speedKmh, 60);
      expect(d.coolantC, 83);
      expect(d.batteryV, 14.2);
      expect(d.loadPct, closeTo(50.2, 0.1));
      expect(d.throttlePct, 20);
      expect(d.intakeC, 25);
      expect(d.checkEngine, isTrue);
      expect(d.troubleCodes, 2);

      // Never sent anything but whitelisted reads.
      expect(fake.sent.every(Elm327.isAllowed), isTrue);
      obd.dispose();
    });

    test('waits for the ignition when the ECU is off', () async {
      final obd = ObdService(FakeElm(ecuOn: false), prefs);
      await obd.connect(const BtDevice('OBDII', 'AA:BB'), poll: false);
      expect(obd.state, ObdState.noEcu);
      expect(obd.data.batteryV, 14.2, reason: 'adapter still reads the battery');
      expect(obd.data.rpm, isNull);
      obd.dispose();
    });

    test('link loss clears data; manual disconnect can forget the adapter', () async {
      final fake = FakeElm();
      final obd = ObdService(fake, prefs);
      await obd.connect(const BtDevice('OBDII', 'AA:BB'), poll: false);
      await obd.pollOnce();
      fake.dropLink();
      await Future<void>.delayed(Duration.zero);
      expect(obd.state, ObdState.disconnected);
      expect(obd.data.rpm, isNull);
      expect(obd.error, isNotNull);

      await obd.disconnect(forget: true);
      expect(obd.savedAddress, isNull);
      obd.dispose();
    });

    test('reports unavailable when there is no Bluetooth Classic', () async {
      final obd = ObdService(FakeElm(available: false), prefs);
      await obd.autoConnect();
      expect(obd.state, ObdState.unavailable);
      obd.dispose();
    });
  });
}
