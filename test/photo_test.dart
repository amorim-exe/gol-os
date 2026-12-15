import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:golmulti/service/photo_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tmp;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    tmp = await Directory.systemTemp.createTemp('gol_photo');
  });

  tearDown(() => tmp.delete(recursive: true));

  test('copies the picture, replaces the old one and removes it', () async {
    final photos = PhotoService(prefs, () async => tmp);
    expect(photos.path, isNull);

    expect(await photos.setPhoto(name: 'Familia.JPG', bytes: Stream.value([1, 2, 3])), isTrue);
    final first = photos.path!;
    expect(first, startsWith(tmp.path));
    expect(first, endsWith('.jpg'));
    expect(File(first).readAsBytesSync(), [1, 2, 3]);

    await Future<void>.delayed(const Duration(milliseconds: 2)); // new file name
    await photos.setPhoto(name: 'carro.png', bytes: Stream.value([4]));
    expect(photos.path, isNot(first));
    expect(File(first).existsSync(), isFalse, reason: 'old copy deleted');

    expect(PhotoService(prefs, () async => tmp).path, photos.path, reason: 'persisted');

    final second = photos.path!;
    await photos.remove();
    expect(photos.path, isNull);
    expect(File(second).existsSync(), isFalse);
  });

  test('rejects files that are not images', () async {
    final photos = PhotoService(prefs, () async => tmp);
    expect(await photos.setPhoto(name: 'musica.mp3', bytes: Stream.value([1])), isFalse);
    expect(photos.path, isNull);
  });

  test('forgets a picture whose file disappeared', () async {
    await prefs.setString('dashboardPhoto', '${tmp.path}/sumiu.jpg');
    expect(PhotoService(prefs, () async => tmp).path, isNull);
  });
}
