import 'package:flutter_test/flutter_test.dart';
import 'package:golmulti/service/system_service.dart';

import 'fake_system.dart';

void main() {
  test('reads volume, brightness and the installed apps', () async {
    final s = SystemService(FakeSystem());
    await s.refresh();
    expect(s.supported, isTrue);
    expect(s.volume, (7, 15));
    expect(s.brightness, 0.6);
    expect(s.apps.map((a) => a.name), ['Waze', 'Spotify']);

    await s.changeVolume(up: true);
    expect(s.volume, (8, 15));
  });

  test('brightness moves in 20% steps and never goes dark', () async {
    final fake = FakeSystem()..bright = 0.4;
    final s = SystemService(fake);
    await s.refresh();
    await s.changeBrightness(up: false);
    expect(fake.bright, 0.2);
    await s.changeBrightness(up: false);
    expect(fake.bright, 0.2);
    await s.changeBrightness(up: true);
    expect(fake.bright, closeTo(0.4, 1e-9));
  });

  test('does nothing off the head unit', () async {
    final fake = FakeSystem(supported: false);
    final s = SystemService(fake);
    await s.refresh();
    await s.changeVolume(up: true);
    expect(s.supported, isFalse);
    expect(s.volume, isNull);
    expect(fake.vol, 7);
  });
}
