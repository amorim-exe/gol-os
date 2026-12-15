import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../repository/playlist_repository_impl.dart';
import '../repository/track_repository_impl.dart';
import 'geolocator_provider.dart';
import 'library_service.dart';
import 'navigation_launcher.dart';
import 'player_service.dart';
import 'playlist_service.dart';
import 'settings_service.dart';
import 'trip_service.dart';
import 'vehicle_service.dart';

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
  late NavigationLauncher navigation;

  /// Download map tiles. Off in widget tests, which have no network.
  late bool liveMap;

  Future<void> init({
    SharedPreferences? prefs,
    NavigationLauncher? navigation,
    LocationProvider? location,
    bool liveMap = true,
  }) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    library = LibraryService(TrackRepositoryImpl(p), getApplicationDocumentsDirectory);
    playlists = PlaylistService(PlaylistRepositoryImpl(p));
    player = PlayerService(library);
    settings = SettingsService(p);
    vehicle = VehicleService(p);
    trip = TripService(location ?? GeolocatorProvider());
    this.navigation = navigation ?? NavigationLauncher();
    this.liveMap = liveMap;
  }
}
