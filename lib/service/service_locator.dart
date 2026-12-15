import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../repository/playlist_repository_impl.dart';
import '../repository/track_repository_impl.dart';
import 'geolocator_provider.dart';
import 'external_media_service.dart';
import 'library_service.dart';
import '../media/external_media.dart';
import '../obd/obd_transport.dart';
import '../system/system_controls.dart';
import 'navigation_launcher.dart';
import 'obd_service.dart';
import 'photo_service.dart';
import 'system_service.dart';
import 'player_service.dart';
import 'playlist_service.dart';
import 'settings_service.dart';
import 'trip_service.dart';
import 'vehicle_service.dart';
import 'weather_service.dart';

class ServiceLocator {
  static final ServiceLocator _instance = ServiceLocator._internal();
  factory ServiceLocator() => _instance;
  ServiceLocator._internal();

  late LibraryService library;
  late PlaylistService playlists;
  late PlayerService player;
  late SettingsService settings;
  late VehicleService vehicle;
  late TripService trip;
  late ObdService obd;
  late ExternalMediaService externalMedia;
  late PhotoService photo;
  late WeatherService weather;
  late SystemService system;
  late NavigationLauncher navigation;

  /// Download map tiles. Off in widget tests, which have no network.
  late bool liveMap;

  Future<void> init({
    SharedPreferences? prefs,
    NavigationLauncher? navigation,
    LocationProvider? location,
    Future<Directory> Function()? storageDir,
    ObdTransport? obdTransport,
    ExternalMediaSource? externalMediaSource,
    JsonFetcher? weatherFetch,
    SystemControls? systemControls,
    bool liveMap = true,
  }) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    final storage = storageDir ?? getApplicationDocumentsDirectory;
    library = LibraryService(TrackRepositoryImpl(p), storage);
    photo = PhotoService(p, storage);
    weather = WeatherService(fetch: weatherFetch);
    system = SystemService(systemControls ?? PlatformSystemControls());
    playlists = PlaylistService(PlaylistRepositoryImpl(p));
    player = PlayerService(library);
    settings = SettingsService(p);
    vehicle = VehicleService(p);
    trip = TripService(location ?? GeolocatorProvider());
    obd = ObdService(obdTransport ?? PlatformBluetoothTransport(), p);
    externalMedia = ExternalMediaService(externalMediaSource ?? PlatformExternalMedia());
    this.navigation = navigation ?? NavigationLauncher();
    this.liveMap = liveMap;
  }
}
