import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:golmulti/core/format.dart';
import 'package:golmulti/repository/playlist_repository_impl.dart';
import 'package:golmulti/repository/track_repository_impl.dart';
import 'package:golmulti/service/library_service.dart';
import 'package:golmulti/service/navigation_launcher.dart';
import 'package:golmulti/service/playlist_service.dart';
import 'package:golmulti/service/settings_service.dart';
import 'package:golmulti/service/vehicle_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

PickedAudio audio(String name, [List<int> bytes = const [1, 2, 3]]) =>
    PickedAudio(name: name, bytes: Stream.value(bytes), size: bytes.length);

void main() {
  late SharedPreferences prefs;
  late Directory tmp;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    tmp = await Directory.systemTemp.createTemp('g5os_test');
  });

  tearDown(() => tmp.delete(recursive: true));

  group('format', () {
    test('clock 24h and 12h', () {
      final t = DateTime(2026, 12, 15, 21, 5);
      expect(formatClock(t, use24h: true), '21:05');
      expect(formatClock(t, use24h: false), '9:05 PM');
      expect(formatClock(DateTime(2026, 1, 1, 0, 30), use24h: false), '12:30 AM');
    });

    test('long date in Portuguese', () {
      expect(formatLongDate(DateTime(2026, 12, 15)), 'Terça-feira, 15 de dezembro');
    });

    test('duration and km', () {
      expect(formatDuration(const Duration(minutes: 3, seconds: 7)), '3:07');
      expect(formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
      expect(formatKm(123456), '123.456 km');
      expect(formatKm(950), '950 km');
      expect(formatKm(-100), '-100 km');
      expect(formatKm(-1500), '-1.500 km');
    });
  });

  group('LibraryService', () {
    LibraryService make() => LibraryService(TrackRepositoryImpl(prefs), () async => tmp);

    test('parses artist and title from file names', () {
      expect(LibraryService.parseFileName('Legião Urbana - Tempo Perdido.mp3'), (
        'Legião Urbana',
        'Tempo Perdido',
      ));
      expect(LibraryService.parseFileName('03 - Faroeste_Caboclo.flac'), ('', 'Faroeste Caboclo'));
      expect(LibraryService.parseFileName('musica.mp3'), ('', 'musica'));
    });

    test('imports audio files, copies them and skips other files', () async {
      final lib = make();
      final added = await lib.importFiles([
        audio('B - Segunda.mp3'),
        audio('A - Primeira.m4a'),
        audio('capa.jpg'),
      ]);
      expect(added, 2);
      expect(lib.tracks.map((t) => t.title), ['Primeira', 'Segunda']);
      for (final t in lib.tracks) {
        expect(File(t.filePath).existsSync(), isTrue);
        expect(t.filePath, startsWith(tmp.path));
      }
    });

    test('library survives a restart', () async {
      await make().importFiles([audio('X - Y.mp3')]);
      final reloaded = make();
      expect(reloaded.tracks.single.title, 'Y');
      expect(reloaded.tracks.single.artist, 'X');
    });

    test('favorites, play count, search, rename and delete', () async {
      final lib = make();
      await lib.importFiles([audio('Rush - Tom Sawyer.mp3'), audio('Titãs - Epitáfio.mp3')]);
      final rush = lib.tracks.firstWhere((t) => t.artist == 'Rush');

      await lib.toggleFavorite(rush.id);
      expect(lib.favorites.single.id, rush.id);

      await lib.registerPlay(rush.id);
      await lib.registerPlay(rush.id);
      expect(lib.mostPlayed.single.playCount, 2);

      expect(lib.search('titãs').single.title, 'Epitáfio');
      expect(lib.search('  ').length, 2);

      await lib.rename(rush.id, title: 'Limelight', artist: 'Rush');
      expect(lib.byId(rush.id)!.title, 'Limelight');

      await lib.delete(rush.id);
      expect(lib.byId(rush.id), isNull);
      expect(File(rush.filePath).existsSync(), isFalse);
    });
  });

  group('PlaylistService', () {
    test('create, add, reorder, remove, forget and delete', () async {
      final svc = PlaylistService(PlaylistRepositoryImpl(prefs));
      final p = await svc.create('  Estrada  ');
      expect(p.name, 'Estrada');

      await svc.addTrack(p.id, 'a');
      await svc.addTrack(p.id, 'b');
      await svc.addTrack(p.id, 'c');
      await svc.addTrack(p.id, 'a'); // no duplicates
      expect(svc.byId(p.id)!.trackIds, ['a', 'b', 'c']);

      await svc.moveTrack(p.id, 0, 2);
      expect(svc.byId(p.id)!.trackIds, ['b', 'c', 'a']);

      await svc.removeTrack(p.id, 'c');
      await svc.forgetTrack('b');
      expect(svc.byId(p.id)!.trackIds, ['a']);

      expect(PlaylistService(PlaylistRepositoryImpl(prefs)).byId(p.id)!.trackIds, [
        'a',
      ], reason: 'persisted');

      await svc.delete(p.id);
      expect(svc.playlists, isEmpty);
    });
  });

  group('VehicleService', () {
    test('oil change status', () async {
      final v = VehicleService(prefs);
      expect(v.oilStatus, MaintenanceStatus.unknown);

      await v.registerOilChange(km: 100000);
      expect(v.odometerKm, 100000);
      expect(v.nextOilChangeKm, 110000);
      expect(v.oilStatus, MaintenanceStatus.ok);

      await v.setOdometer(109500);
      expect(v.oilStatus, MaintenanceStatus.soon);
      expect(v.kmToOilChange, 500);

      await v.setOdometer(110200);
      expect(v.oilStatus, MaintenanceStatus.overdue);

      await v.setOilInterval(15000);
      expect(v.oilStatus, MaintenanceStatus.ok);
    });

    test('ignores corrupt stored data', () async {
      SharedPreferences.setMockInitialValues({'tracks': 'not json'});
      final p = await SharedPreferences.getInstance();
      expect(TrackRepositoryImpl(p).getAll(), isEmpty);
    });
  });

  group('Settings and navigation', () {
    test('settings persist with defaults', () async {
      final s = SettingsService(prefs);
      expect(s.use24h, isTrue);
      expect(s.navApp, NavApp.googleMaps);
      await s.setNavApp(NavApp.waze);
      await s.setCity(' Campinas ');
      final again = SettingsService(prefs);
      expect(again.navApp, NavApp.waze);
      expect(again.city, 'Campinas');
    });

    test('builds Google Maps and Waze links', () {
      expect(
        NavigationLauncher.uriFor(NavApp.googleMaps, destination: 'Av. Paulista, 1000').toString(),
        'https://www.google.com/maps/dir/?api=1&destination=Av.+Paulista%2C+1000',
      );
      expect(
        NavigationLauncher.uriFor(NavApp.waze, destination: 'Ibirapuera').toString(),
        'https://waze.com/ul?q=Ibirapuera&navigate=yes',
      );
      expect(NavigationLauncher.uriFor(NavApp.waze).toString(), 'https://waze.com/ul');
    });

    test('reports failure when no app opens the link', () async {
      final nav = NavigationLauncher(launch: (_) async => throw Exception('no activity'));
      expect(await nav.open(NavApp.googleMaps), isFalse);
    });
  });
}
