import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../repository/playlist_repository_impl.dart';
import '../repository/track_repository_impl.dart';
import 'library_service.dart';
import 'navigation_launcher.dart';
import 'player_service.dart';
import 'playlist_service.dart';
import 'settings_service.dart';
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
  late NavigationLauncher navigation;

  Future<void> init({SharedPreferences? prefs, NavigationLauncher? navigation}) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    library = LibraryService(TrackRepositoryImpl(p), getApplicationDocumentsDirectory);
    playlists = PlaylistService(PlaylistRepositoryImpl(p));
    player = PlayerService(library);
    settings = SettingsService(p);
    vehicle = VehicleService(p);
    this.navigation = navigation ?? NavigationLauncher();
  }
}
