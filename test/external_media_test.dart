import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:golmulti/service/external_media_service.dart';

import 'fake_media.dart';

void main() {
  test('unsupported outside Android', () async {
    final s = ExternalMediaService(FakeExternalMedia(supported: false));
    await s.start();
    expect(s.access, ExternalMediaAccess.unsupported);
  });

  test('tracks access, the current song and its controls', () async {
    final src = FakeExternalMedia();
    final s = ExternalMediaService(src);
    await s.start();
    expect(s.access, ExternalMediaAccess.unknown);

    s.onEvent({'access': false});
    expect(s.access, ExternalMediaAccess.denied);
    expect(s.track, isNull);

    s.onEvent(FakeExternalMedia.bluetoothTrack());
    final t = s.track!;
    expect(s.access, ExternalMediaAccess.granted);
    expect(t.title, 'Tempo Perdido');
    expect(t.artist, 'Legião Urbana');
    expect(t.isBluetooth, isTrue);
    expect(t.duration, const Duration(minutes: 5));
    expect(t.canSkipNext && t.canSkipPrevious, isTrue);

    await s.togglePlay(); // playing -> pause
    await s.next();
    await s.previous();
    await s.seek(const Duration(seconds: 90));
    expect(src.commands, ['pause', 'next', 'previous', 'seek:90000']);

    s.onEvent({'access': true}); // nothing playing anymore
    expect(s.track, isNull);
    s.dispose();
  });

  test('position moves on while playing and stops at the end', () {
    final s = ExternalMediaService(FakeExternalMedia());
    s.onEvent(FakeExternalMedia.bluetoothTrack());
    final t = s.track!;
    expect(t.positionAt(t.receivedAt.add(const Duration(seconds: 5))), const Duration(seconds: 65));
    expect(t.positionAt(t.receivedAt.add(const Duration(hours: 1))), const Duration(minutes: 5));

    s.onEvent(FakeExternalMedia.bluetoothTrack(playing: false));
    final paused = s.track!;
    expect(
      paused.positionAt(paused.receivedAt.add(const Duration(seconds: 5))),
      const Duration(seconds: 60),
    );
  });

  test('keeps album art across updates of the same song, drops it on a new one', () {
    final s = ExternalMediaService(FakeExternalMedia());
    final art = Uint8List.fromList([1, 2, 3]);
    s.onEvent({...FakeExternalMedia.bluetoothTrack(), 'art': art});
    expect(s.track!.art, art);
    s.onEvent(FakeExternalMedia.bluetoothTrack(playing: false)); // same song, no art sent
    expect(s.track!.art, art);
    s.onEvent({...FakeExternalMedia.bluetoothTrack(), 'artKey': 'other', 'title': 'Outra'});
    expect(s.track!.art, isNull);
  });

  test('apps that report no actions still get the skip buttons', () {
    final s = ExternalMediaService(FakeExternalMedia());
    s.onEvent({...FakeExternalMedia.bluetoothTrack(), 'actions': 0});
    expect(s.track!.canSkipNext, isTrue);
    s.onEvent({...FakeExternalMedia.bluetoothTrack(), 'actions': 512});
    expect(s.track!.canSkipNext, isFalse);
  });
}
