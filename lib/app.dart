import 'package:material_ui/material_ui.dart';

import 'core/route_tracker.dart';
import 'core/theme.dart';
import 'screens/car/car_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/maps/maps_screen.dart';
import 'screens/music/music_screen.dart';
import 'screens/music/now_playing_screen.dart';
import 'screens/music/playlist_screen.dart';
import 'screens/obd/obd_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'widgets/notch.dart';

/// Root widget. Expects [ServiceLocator.init] to have run.
class G5OS extends StatelessWidget {
  const G5OS({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gol',
      theme: G5Theme.build(),
      navigatorKey: appNavigatorKey,
      navigatorObservers: [routeTracker],
      builder: (context, child) => Notch(child: child ?? const SizedBox.shrink()),
      initialRoute: '/',
      routes: {
        '/': (_) => const HomeScreen(),
        '/music': (_) => const MusicScreen(),
        '/now-playing': (_) => const NowPlayingScreen(),
        '/maps': (_) => const MapsScreen(),
        '/car': (_) => const CarScreen(),
        '/settings': (_) => const SettingsScreen(),
        '/obd': (_) => const ObdScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/playlist' && settings.arguments is String) {
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => PlaylistScreen(playlistId: settings.arguments as String),
          );
        }
        return null;
      },
    );
  }
}
