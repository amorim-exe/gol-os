import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'service/service_locator.dart';
import 'screens/home/home_screen.dart';
import 'screens/media/media_detail_screen.dart';
import 'screens/media/favorites_screen.dart';
import 'screens/playlist/playlist_list_screen.dart';
import 'screens/playlist/playlist_detail_screen.dart';
import 'screens/profile/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  ServiceLocator().init();

  runApp(const G5OS());
}

class G5OS extends StatelessWidget {
  const G5OS({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Motion',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeScreen(),
        '/media/:id': (context) {
          final id = ModalRoute.of(context)!.settings.arguments as String;
          return MediaDetailScreen(mediaId: id);
        },
        '/favorites': (context) => const FavoritesScreen(),
        '/playlists': (context) => const PlaylistListScreen(),
        '/playlist/:id': (context) {
          final id = ModalRoute.of(context)!.settings.arguments as String;
          return PlaylistDetailScreen(playlistId: id);
        },
        '/profile': (context) => const ProfileScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name?.startsWith('/media/') == true) {
          final id = settings.name!.split('/')[2];
          return MaterialPageRoute(
            builder: (context) => MediaDetailScreen(mediaId: id),
          );
        }
        if (settings.name?.startsWith('/playlist/') == true) {
          final id = settings.name!.split('/')[2];
          return MaterialPageRoute(
            builder: (context) => PlaylistDetailScreen(playlistId: id),
          );
        }
        return null;
      },
    );
  }
}