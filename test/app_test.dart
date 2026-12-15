import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:golmulti/app.dart';
import 'package:golmulti/obd/obd_transport.dart';
import 'package:golmulti/service/navigation_launcher.dart';
import 'package:golmulti/service/service_locator.dart';
import 'package:golmulti/service/settings_service.dart';
import 'package:golmulti/service/trip_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_location.dart';
import 'fake_media.dart';
import 'fake_obd.dart';
import 'fake_system.dart';

void main() {
  final launched = <Uri>[];
  late FakeLocation gps;
  late FakeElm obdFake;
  late FakeExternalMedia media;
  late FakeSystem system;

  Future<void> boot(
    WidgetTester tester, [
    Map<String, Object> prefs = const {},
    bool obdAvailable = true,
  ]) async {
    // Typical 1024x600 head unit, landscape.
    tester.view.physicalSize = const Size(1024, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(prefs);
    launched.clear();
    gps = FakeLocation();
    obdFake = FakeElm(available: obdAvailable);
    media = FakeExternalMedia();
    system = FakeSystem();
    await ServiceLocator().init(
      prefs: await SharedPreferences.getInstance(),
      location: gps,
      obdTransport: obdFake,
      externalMediaSource: media,
      systemControls: system,
      liveMap: false,
      navigation: NavigationLauncher(
        launch: (uri) async {
          launched.add(uri);
          return true;
        },
      ),
    );
    await tester.pumpWidget(const G5OS());
    await tester.pump();
  }

  testWidgets('dashboard shows clock, city, dock and honest empty readings', (tester) async {
    await boot(tester);
    expect(find.text('São Paulo'), findsOneWidget);
    expect(find.text('Adicionar foto'), findsOneWidget);
    expect(find.text('Viagem km'), findsOneWidget);
    for (final label in ['Música', 'Mapas', 'Carro', 'Config']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Nenhuma música'), findsOneWidget);
    expect(find.text('Para onde?'), findsOneWidget);
    expect(find.text('OBD'), findsOneWidget);
    // No GPS fix and no OBD-II yet: gauges show a dash, not made-up numbers.
    expect(find.text('Procurando GPS'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(4)); // speed, rpm, battery, engine
    // Oil change lives on the Car screen only.
    expect(find.textContaining('óleo'), findsNothing);
  });

  testWidgets('dashboard shows live GPS speed and trip distance', (tester) async {
    await boot(tester);
    await ServiceLocator().trip.start();
    final t0 = DateTime(2026, 12, 15, 8);
    gps.controller.add(TripSample(latitude: -23.55, longitude: -46.63, speedMps: 0, time: t0));
    gps.controller.add(
      TripSample(
        latitude: -23.56,
        longitude: -46.63,
        speedMps: 16.7,
        time: t0.add(const Duration(seconds: 60)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('GPS ativo'), findsOneWidget);
    expect(find.text('60'), findsWidgets); // km/h on the dial (and max)
    expect(find.text('1,1'), findsOneWidget); // ~1.1 km driven
  });

  testWidgets('music screen with an empty library explains how to add songs', (tester) async {
    await boot(tester);
    await tester.tap(find.text('Música'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nenhuma música ainda'), findsOneWidget);
    expect(find.text('Adicionar'), findsOneWidget);
  });

  testWidgets('music screen lists stored tracks and favorites', (tester) async {
    await boot(tester, {
      'tracks':
          '[{"id":"1","createdAt":"2026-01-01T00:00:00.000","updatedAt":"2026-01-01T00:00:00.000",'
          '"title":"Tempo Perdido","artist":"Legião Urbana","filePath":"/x.mp3","isFavorite":true}]',
    });
    await tester.tap(find.text('Música'));
    await tester.pumpAndSettle();
    expect(find.text('Tempo Perdido'), findsWidgets);
    expect(find.text('Legião Urbana'), findsOneWidget);

    await tester.tap(find.text('Favoritas'));
    await tester.pumpAndSettle();
    expect(find.text('Tempo Perdido'), findsWidgets);
  });

  testWidgets('create a playlist from the music screen', (tester) async {
    await boot(tester);
    await tester.tap(find.text('Música'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Playlists'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nova playlist'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Viagem');
    await tester.tap(find.text('Criar'));
    await tester.pumpAndSettle();

    expect(find.text('Viagem'), findsOneWidget); // playlist screen title
    expect(ServiceLocator().playlists.playlists.single.name, 'Viagem');
  });

  testWidgets('maps opens the chosen app with the destination', (tester) async {
    await boot(tester);
    await tester.tap(find.text('Mapas'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Waze'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ibirapuera');
    await tester.tap(find.text('Ir'));
    await tester.pumpAndSettle();

    expect(launched.single.host, 'waze.com');
    expect(launched.single.queryParameters['q'], 'Ibirapuera');
  });

  testWidgets('maps asks for the home address once, then saves it', (tester) async {
    await boot(tester);
    await tester.tap(find.text('Mapas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Casa'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Rua A, 10');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(ServiceLocator().settings.homeAddress, 'Rua A, 10');
    expect(launched.single.queryParameters['destination'], 'Rua A, 10');
  });

  testWidgets('car screen records an oil change', (tester) async {
    await boot(tester);
    await tester.tap(find.text('Carro'));
    await tester.pumpAndSettle();
    expect(find.text('Registre a última troca'), findsOneWidget);

    await tester.tap(find.text('Registrar troca'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '120000');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Faltam 10.000 km'), findsOneWidget);
    expect(find.text('120.000 km'), findsOneWidget);
  });

  testWidgets('settings switch the clock to 12 hours', (tester) async {
    await boot(tester);
    await tester.tap(find.text('Config'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Relógio 24 horas'));
    await tester.pumpAndSettle();
    expect(ServiceLocator().settings.use24h, isFalse);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate((w) => w is Text && (w.data == 'AM' || w.data == 'PM')),
      findsOneWidget,
    );
  });

  testWidgets('dashboard shows engine data from the OBD-II adapter', (tester) async {
    await boot(tester);
    final obd = ServiceLocator().obd;
    await tester.runAsync(() async {
      await obd.connect(const BtDevice('OBDII', 'AA:BB'), poll: false);
      await obd.pollOnce();
    });
    await tester.pump();

    expect(find.text('1726'), findsOneWidget); // rpm dial
    expect(find.text('60'), findsWidgets); // speed from the car's sensor
    expect(find.text('83'), findsOneWidget); // coolant °C
    expect(find.text('14,2'), findsOneWidget); // battery V
    expect(find.text('Injeção'), findsOneWidget); // check engine light on
    await obd.disconnect();
  });

  testWidgets('OBD screen lists paired adapters first', (tester) async {
    await boot(tester);
    await tester.tap(find.text('OBD'));
    await tester.pumpAndSettle();
    expect(find.text('Desconectado'), findsOneWidget);
    final adapter = tester.getTopLeft(find.text('OBDII'));
    final headset = tester.getTopLeft(find.text('Fone JBL'));
    expect(adapter.dy, lessThan(headset.dy));
    expect(find.textContaining('Somente leitura'), findsOneWidget);
  });

  testWidgets('OBD screen explains when Bluetooth OBD is unavailable', (tester) async {
    await boot(tester, const {}, false);
    await tester.tap(find.text('Config'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Adaptador OBD-II'), 200);
    await tester.tap(find.text('Adaptador OBD-II'));
    await tester.pumpAndSettle();
    expect(find.textContaining('funciona na central Android'), findsOneWidget);
  });

  testWidgets('dock shows and controls the phone music over Bluetooth', (tester) async {
    await boot(tester);
    await ServiceLocator().externalMedia.start();
    media.controller.add(FakeExternalMedia.bluetoothTrack());
    await tester.pump(); // deliver the event
    await tester.pump();

    expect(find.text('TEMPO PERDIDO'), findsOneWidget);
    expect(find.text('Legião Urbana · Música BT'), findsOneWidget);
    expect(find.text('Nenhuma música'), findsNothing);

    await tester.tap(find.byTooltip('Pausar'));
    await tester.tap(find.byTooltip('Próxima'));
    await tester.pump();
    expect(media.commands, ['pause', 'next']);

    // Full screen view with album info and progress.
    await tester.tap(find.text('TEMPO PERDIDO'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Tempo Perdido'), findsWidgets);
    expect(find.text('Música BT'), findsOneWidget);
    expect(find.text('5:00'), findsOneWidget);
  });

  testWidgets('settings ask for access to the phone music', (tester) async {
    await boot(tester);
    await ServiceLocator().externalMedia.start();
    media.controller.add({'access': false});
    await tester.pump(); // deliver the event
    await tester.pump();

    await tester.tap(find.text('Config'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Toque para permitir'), 200);
    await tester.tap(find.text('Toque para permitir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir configurações'));
    await tester.pumpAndSettle();
    expect(media.settingsOpened, 1);
  });

  testWidgets('dashboard shows the saved photo', (tester) async {
    final dir = Directory.systemTemp.createTempSync('gol_photo_ui');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/foto.png')..writeAsBytesSync([0]);
    await boot(tester, {'dashboardPhoto': file.path});

    expect(find.text('Adicionar foto'), findsNothing);
    expect(find.byWidgetPredicate((w) => w is Image && w.image is FileImage), findsOneWidget);
  });

  testWidgets('map layout: big map, date, weather, music and icon bar', (tester) async {
    await boot(tester, {'dashboardLayout': 'map'});

    expect(find.text('Para onde?'), findsOneWidget);
    expect(find.text('km/h'), findsOneWidget);
    expect(find.text('CLIMA'), findsOneWidget);
    expect(find.text('Nenhuma música'), findsOneWidget);
    expect(find.byTooltip('Configurações'), findsNothing);
    expect(find.text('Adicionar foto'), findsNothing, reason: 'classic panels hidden');

    // Phone music shows in the big card and the buttons control the phone.
    await ServiceLocator().externalMedia.start();
    media.controller.add(FakeExternalMedia.bluetoothTrack());
    await tester.pump();
    await tester.pump();
    expect(find.text('Tempo Perdido'), findsWidgets);
    expect(find.text('Música BT'), findsOneWidget);
    await tester.tap(find.byTooltip('Próxima'));
    expect(media.commands, ['next']);

    // Drag the progress to the middle: the phone jumps to 2:30.
    await tester.tap(find.byType(Slider));
    await tester.pump();
    expect(media.commands.last, 'seek:150000');

    await tester.tap(find.byTooltip('Config'));
    await tester.pumpAndSettle();
    expect(find.text('Layout da tela inicial'), findsOneWidget);
  });

  testWidgets('settings switch the home layout', (tester) async {
    await boot(tester);
    expect(find.text('Adicionar foto'), findsOneWidget);

    await tester.tap(find.text('Config'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mapa'));
    await tester.pumpAndSettle();
    expect(ServiceLocator().settings.dashboardLayout, DashboardLayout.map);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('CLIMA'), findsOneWidget);
    expect(find.text('Adicionar foto'), findsNothing);
  });

  testWidgets('notch: hidden on home, opens on other screens with controls', (tester) async {
    await boot(tester);
    expect(find.byKey(const ValueKey('notch-pill')), findsNothing);

    await tester.tap(find.text('Carro'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('notch-pill')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('notch-pill')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('notch-panel')), findsOneWidget);
    expect(find.text('7/15'), findsOneWidget);
    expect(find.text('Waze'), findsOneWidget);

    await tester.tap(find.byTooltip('Aumentar volume'));
    await tester.pump();
    expect(find.text('8/15'), findsOneWidget);

    await tester.tap(find.text('Waze'));
    await tester.pumpAndSettle();
    expect(system.launched, ['com.waze']);
    expect(find.byKey(const ValueKey('notch-panel')), findsNothing, reason: 'closes');

    // Back home from the notch: the pill goes away.
    await tester.tap(find.byKey(const ValueKey('notch-pill')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('notch-pill')), findsNothing);
    expect(find.text('Adicionar foto'), findsOneWidget);
  });

  testWidgets('notch closes by itself after a while', (tester) async {
    await boot(tester);
    await tester.tap(find.text('Música'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('notch-pill')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('notch-panel')), findsOneWidget);
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('notch-panel')), findsNothing);
  });
}
