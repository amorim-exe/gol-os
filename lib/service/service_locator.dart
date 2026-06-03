import '../repository/media_repository.dart';
import '../repository/media_repository_impl.dart';
import '../repository/user_repository.dart';
import '../repository/user_repository_impl.dart';
import '../repository/playlist_repository.dart';
import '../repository/playlist_repository_impl.dart';
import '../service/media_service.dart';
import '../service/user_service.dart';
import '../service/playlist_service.dart';

class ServiceLocator {
  static final ServiceLocator _instance = ServiceLocator._internal();
  factory ServiceLocator() => _instance;
  ServiceLocator._internal();

  late final MediaRepository mediaRepository;
  late final UserRepository userRepository;
  late final PlaylistRepository playlistRepository;
  late final MediaService mediaService;
  late final UserService userService;
  late final PlaylistService playlistService;

  void init() {
    mediaRepository = MediaRepositoryImpl();
    userRepository = UserRepositoryImpl();
    playlistRepository = PlaylistRepositoryImpl();

    mediaService = MediaService(mediaRepository);
    userService = UserService(userRepository);
    playlistService = PlaylistService(playlistRepository);
  }
}
